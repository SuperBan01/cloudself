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

    const body = await req.json()
    const { content, images = [] } = body

    if (!content || content.trim().length === 0) {
      return new Response(JSON.stringify({ error: 'Content is required' }), { status: 400 })
    }

    const blockedWords = ['spam', 'abuse']
    if (blockedWords.some(w => content.toLowerCase().includes(w))) {
      return new Response(JSON.stringify({ error: 'Content violates community guidelines' }), { status: 400 })
    }

    const { data, error } = await supabaseClient
      .from('posts')
      .insert({
        user_id: user.id,
        content: content.trim(),
        images
      })
      .select('*, users:user_id (id, nickname, avatar_url, birth_date)')
      .single()

    if (error) {
      return new Response(JSON.stringify({ error: error.message }), { status: 400 })
    }

    await supabaseClient.rpc('increment_posts_count', { user_id: user.id })

    // 同时写入 memory_tokens，让动态也出现在个人意识Token中
    const trimmedContent = content.trim()
    await supabaseClient
      .from('memory_tokens')
      .insert({
        user_id: user.id,
        type: 'TEXT',
        content: trimmedContent,
        tags: [],
        memory_date: new Date().toISOString().split('T')[0],
        token_count: trimmedContent.length
      })

    await supabaseClient.rpc('increment_memory_tokens_count', { user_id: user.id })

    // 扁平化为 Swift Post 模型匹配的字段
    const post = {
      ...data,
      author_id: data.users?.id ?? data.user_id,
      author_name: data.users?.nickname ?? '匿名',
      author_avatar: data.users?.avatar_url,
      author_birth_date: data.users?.birth_date
    }

    return new Response(JSON.stringify(post), { status: 200 })
  } catch (err) {
    console.error('Unexpected error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), { status: 500 })
  }
})
