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
    const { postId } = body

    if (!postId) {
      return new Response(JSON.stringify({ error: 'postId is required' }), { status: 400 })
    }

    const { data: existingLike } = await supabaseClient
      .from('likes')
      .select('id')
      .eq('user_id', user.id)
      .eq('post_id', postId)
      .maybeSingle()

    if (existingLike) {
      const { error } = await supabaseClient
        .from('likes')
        .delete()
        .eq('id', existingLike.id)

      if (error) {
        return new Response(JSON.stringify({ error: error.message }), { status: 400 })
      }

      await supabaseClient.rpc('decrement_likes_count', { post_id: postId })
      return new Response(JSON.stringify({ liked: false }), { status: 200 })
    } else {
      const { error } = await supabaseClient
        .from('likes')
        .insert({ user_id: user.id, post_id: postId })

      if (error) {
        return new Response(JSON.stringify({ error: error.message }), { status: 400 })
      }

      await supabaseClient.rpc('increment_likes_count', { post_id: postId })
      return new Response(JSON.stringify({ liked: true }), { status: 200 })
    }
  } catch (err) {
    console.error('Unexpected error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), { status: 500 })
  }
})
