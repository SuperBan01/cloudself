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
    const { postId, content } = body

    if (!postId || !content || content.trim().length === 0) {
      return new Response(JSON.stringify({ error: 'postId and content are required' }), { status: 400 })
    }

    const { data, error } = await supabaseClient
      .from('comments')
      .insert({
        post_id: postId,
        user_id: user.id,
        content: content.trim()
      })
      .select('*, users:user_id (id, nickname, avatar_url)')
      .single()

    if (error) {
      return new Response(JSON.stringify({ error: error.message }), { status: 400 })
    }

    await supabaseClient.rpc('increment_comments_count', { post_id: postId })

    // 扁平化为前端模型匹配的字段
    const comment = {
      ...data,
      author_id: data.users?.id ?? data.user_id,
      author_name: data.users?.nickname ?? '匿名',
      author_avatar: data.users?.avatar_url
    }

    return new Response(JSON.stringify(comment), { status: 200 })
  } catch (err) {
    console.error('Unexpected error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), { status: 500 })
  }
})
