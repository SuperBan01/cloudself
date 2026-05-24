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
    const { targetUserId } = body

    if (!targetUserId || targetUserId === user.id) {
      return new Response(JSON.stringify({ error: 'Invalid targetUserId' }), { status: 400 })
    }

    const { data: existingFollow } = await supabaseClient
      .from('follows')
      .select('id')
      .eq('follower_id', user.id)
      .eq('following_id', targetUserId)
      .maybeSingle()

    if (existingFollow) {
      const { error } = await supabaseClient
        .from('follows')
        .delete()
        .eq('id', existingFollow.id)

      if (error) {
        return new Response(JSON.stringify({ error: error.message }), { status: 400 })
      }

      await supabaseClient.rpc('decrement_following_count', { user_id: user.id })
      await supabaseClient.rpc('decrement_followers_count', { user_id: targetUserId })

      return new Response(JSON.stringify({ following: false }), { status: 200 })
    } else {
      const { error } = await supabaseClient
        .from('follows')
        .insert({ follower_id: user.id, following_id: targetUserId })

      if (error) {
        return new Response(JSON.stringify({ error: error.message }), { status: 400 })
      }

      await supabaseClient.rpc('increment_following_count', { user_id: user.id })
      await supabaseClient.rpc('increment_followers_count', { user_id: targetUserId })

      return new Response(JSON.stringify({ following: true }), { status: 200 })
    }
  } catch (err) {
    console.error('Unexpected error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), { status: 500 })
  }
})
