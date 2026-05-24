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

    const url = new URL(req.url)
    const postId = url.searchParams.get('postId')
    const limit = parseInt(url.searchParams.get('limit') ?? '50')

    if (!postId) {
      return new Response(JSON.stringify({ error: 'postId is required' }), { status: 400 })
    }

    const { data: comments, error } = await supabaseClient
      .from('comments')
      .select(`
        id, post_id, content, created_at,
        users:user_id (id, nickname, avatar_url)
      `)
      .eq('post_id', postId)
      .order('created_at', { ascending: true })
      .limit(limit)

    if (error) {
      return new Response(JSON.stringify({ error: error.message }), { status: 400 })
    }

    const result = comments?.map((comment: any) => ({
      id: comment.id,
      post_id: comment.post_id,
      content: comment.content,
      created_at: comment.created_at,
      author_id: comment.users?.id ?? comment.user_id,
      author_name: comment.users?.nickname ?? '匿名',
      author_avatar: comment.users?.avatar_url
    }))

    return new Response(JSON.stringify({ comments: result }), { status: 200 })
  } catch (err) {
    console.error('Unexpected error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), { status: 500 })
  }
})
