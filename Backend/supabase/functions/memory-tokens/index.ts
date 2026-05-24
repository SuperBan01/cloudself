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

    // GET - 获取用户的记忆碎片
    if (req.method === 'GET') {
      const url = new URL(req.url)
      const cursor = url.searchParams.get('cursor')
      const limit = parseInt(url.searchParams.get('limit') ?? '50')

      let query = supabaseClient
        .from('memory_tokens')
        .select('id, user_id, type, content, media_url, token_count, tags, date:memory_date, created_at')
        .eq('user_id', user.id)
        .order('memory_date', { ascending: false })
        .limit(limit)

      if (cursor) {
        query = query.lt('memory_date', cursor)
      }

      const { data, error } = await query

      if (error) {
        return new Response(JSON.stringify({ error: error.message }), { status: 400 })
      }

      // 统计
      const { data: stats } = await supabaseClient
        .from('memory_tokens')
        .select('token_count')
        .eq('user_id', user.id)

      const totalTokens = stats?.reduce((sum, t) => sum + (t.token_count || 0), 0) ?? 0
      const totalFragments = stats?.length ?? 0

      return new Response(JSON.stringify({
        tokens: data,
        stats: {
          memoryFragments: totalFragments,
          awarenessTokens: totalTokens
        }
      }), { status: 200 })
    }

    // POST - 创建记忆碎片
    if (req.method === 'POST') {
      const body = await req.json()
      const { type, content, media_url, tags, memory_date, token_count } = body

      if (!content || content.trim().length === 0) {
        return new Response(JSON.stringify({ error: 'Content is required' }), { status: 400 })
      }

      const { data, error } = await supabaseClient
        .from('memory_tokens')
        .insert({
          user_id: user.id,
          type: type || 'TEXT',
          content: content.trim(),
          media_url,
          tags: tags || [],
          memory_date: memory_date || new Date().toISOString().split('T')[0],
          token_count: token_count || content.trim().length
        })
        .select()
        .single()

      if (error) {
        return new Response(JSON.stringify({ error: error.message }), { status: 400 })
      }

      await supabaseClient.rpc('increment_memory_tokens_count', { user_id: user.id })

      return new Response(JSON.stringify(data), { status: 200 })
    }

    // DELETE - 删除记忆碎片
    if (req.method === 'DELETE') {
      const url = new URL(req.url)
      const id = url.searchParams.get('id')

      if (!id) {
        return new Response(JSON.stringify({ error: 'id is required' }), { status: 400 })
      }

      const { error } = await supabaseClient
        .from('memory_tokens')
        .delete()
        .eq('id', id)
        .eq('user_id', user.id)

      if (error) {
        return new Response(JSON.stringify({ error: error.message }), { status: 400 })
      }

      return new Response(JSON.stringify({ success: true }), { status: 200 })
    }

    return new Response(JSON.stringify({ error: 'Method not allowed' }), { status: 405 })
  } catch (err) {
    console.error('Unexpected error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), { status: 500 })
  }
})
