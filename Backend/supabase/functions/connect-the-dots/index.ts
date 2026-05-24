import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

serve(async (req) => {
  try {
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      { global: { headers: { Authorization: req.headers.get('Authorization')! } } }
    )

    const { data: { user } } = await supabaseClient.auth.getUser()
    if (!user) {
      return new Response(JSON.stringify({ error: 'Unauthorized' }), { status: 401 })
    }

    const { data: tokens, error: tokensError } = await supabaseClient
      .from('memory_tokens')
      .select('*')
      .eq('user_id', user.id)
      .order('memory_date', { ascending: true })

    if (tokensError) {
      return new Response(JSON.stringify({ error: tokensError.message }), { status: 400 })
    }

    const nodes = tokens?.map((token: any, index: number) => ({
      id: token.id,
      position: index,
      date: token.memory_date,
      type: token.type,
      summary: token.content.substring(0, 50) + '...',
      token_count: token.token_count,
      tags: token.tags
    })) ?? []

    const connections = analyzeConnections(nodes)

    const result = {
      total_nodes: nodes.length,
      connections,
      timeline: nodes,
      insights: generateInsights(nodes),
      generated_at: new Date().toISOString()
    }

    return new Response(JSON.stringify(result), { status: 200 })
  } catch (err) {
    console.error('Unexpected error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), { status: 500 })
  }
})

function analyzeConnections(nodes: any[]) {
  const connections: { from: string; to: string; strength: number; reason: string }[] = []

  for (let i = 0; i < nodes.length; i++) {
    for (let j = i + 1; j < nodes.length; j++) {
      const a = nodes[i]
      const b = nodes[j]

      const sharedTags = a.tags?.filter((t: string) => b.tags?.includes(t)) ?? []
      if (sharedTags.length > 0) {
        connections.push({
          from: a.id,
          to: b.id,
          strength: sharedTags.length * 0.3,
          reason: `共享标签: ${sharedTags.join(', ')}`
        })
      }

      const dateDiff = Math.abs(
        new Date(a.date).getTime() - new Date(b.date).getTime()
      ) / (1000 * 60 * 60 * 24)

      if (dateDiff < 30) {
        connections.push({
          from: a.id,
          to: b.id,
          strength: Math.max(0.1, 1 - dateDiff / 30),
          reason: `时间相近 (${Math.round(dateDiff)} 天)`
        })
      }
    }
  }

  return connections.sort((a, b) => b.strength - a.strength).slice(0, 20)
}

function generateInsights(nodes: any[]) {
  if (nodes.length === 0) return ['还没有足够的记忆碎片来生成洞察。开始记录吧！']

  const insights: string[] = []
  const types = nodes.reduce((acc: any, n: any) => {
    acc[n.type] = (acc[n.type] || 0) + 1
    return acc
  }, {})

  const dominantType = Object.entries(types).sort((a: any, b: any) => b[1] - a[1])[0]
  insights.push(`你的记忆库中，${dominantType[0]} 类型占比最高 (${Math.round((dominantType[1] as number) / nodes.length * 100)}%)`)

  const totalTokens = nodes.reduce((sum, n) => sum + (n.token_count || 0), 0)
  insights.push(`已累计记录 ${totalTokens} 个意识 Token`)

  const timeSpan = nodes.length > 1
    ? Math.round((new Date(nodes[nodes.length - 1].date).getTime() - new Date(nodes[0].date).getTime()) / (1000 * 60 * 60 * 24 * 30))
    : 0

  if (timeSpan > 0) {
    insights.push(`记忆跨度: ${timeSpan} 个月`)
  }

  return insights
}
