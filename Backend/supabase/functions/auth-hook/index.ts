import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

serve(async (req) => {
  try {
    const { record } = await req.json()
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    )

    const { error } = await supabaseAdmin
      .from('users')
      .insert({
        id: record.id,
        username: record.email?.split('@')[0] ?? record.phone ?? 'user',
        nickname: record.raw_user_meta_data?.nickname ?? '云己用户',
        avatar_url: null,
        bio: '这个人很懒，什么都没写',
        motto: '生命的本质是记忆与连接，每一个 Token 都是不朽的碎片。',
        birth_date: null,
        followers_count: 0,
        following_count: 0,
        likes_count: 0,
        posts_count: 0,
        memory_tokens_count: 0
      })

    if (error) {
      console.error('Error creating user profile:', error)
      return new Response(JSON.stringify({ error: error.message }), { status: 400 })
    }

    return new Response(JSON.stringify({ success: true }), { status: 200 })
  } catch (err) {
    console.error('Unexpected error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), { status: 500 })
  }
})
