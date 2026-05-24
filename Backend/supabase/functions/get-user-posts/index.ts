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
    const userId = url.searchParams.get('userId')
    const cursor = url.searchParams.get('cursor')
    const limit = parseInt(url.searchParams.get('limit') ?? '20')

    const targetUserId = userId ?? user?.id

    if (!targetUserId) {
      return new Response(JSON.stringify({ error: 'userId is required' }), { status: 400 })
    }

    let query = supabaseClient
      .from('posts')
      .select(`
        id, content, images, likes_count, comments_count, reposts_count, created_at,
        users:user_id (id, nickname, avatar_url, birth_date)
      `)
      .eq('user_id', targetUserId)
      .order('created_at', { ascending: false })
      .limit(limit)

    if (cursor) {
      query = query.lt('created_at', cursor)
    }

    const { data: posts, error } = await query

    if (error) {
      return new Response(JSON.stringify({ error: error.message }), { status: 400 })
    }

    let likedPostIds: string[] = []
    if (user && posts && posts.length > 0) {
      const postIds = posts.map((p: any) => p.id)
      const { data: likes } = await supabaseClient
        .from('likes')
        .select('post_id')
        .eq('user_id', user.id)
        .in('post_id', postIds)

      likedPostIds = likes?.map((l: any) => l.post_id) ?? []
    }

    const result = posts?.map((post: any) => ({
      id: post.id,
      content: post.content,
      images: post.images,
      likes_count: post.likes_count,
      comments_count: post.comments_count,
      reposts_count: post.reposts_count,
      created_at: post.created_at,
      author_id: post.users?.id ?? post.user_id,
      author_name: post.users?.nickname ?? '匿名',
      author_avatar: post.users?.avatar_url,
      author_birth_date: post.users?.birth_date,
      isLiked: likedPostIds.includes(post.id)
    }))

    const nextCursor = posts && posts.length === limit
      ? posts[posts.length - 1].created_at
      : null

    return new Response(JSON.stringify({ posts: result, nextCursor }), { status: 200 })
  } catch (err) {
    console.error('Unexpected error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), { status: 500 })
  }
})
