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
    const { bucket, fileName, contentType } = body

    if (!bucket || !fileName || !contentType) {
      return new Response(JSON.stringify({ error: 'bucket, fileName and contentType are required' }), { status: 400 })
    }

    const path = `${user.id}/${Date.now()}_${fileName}`

    const { data, error } = await supabaseClient.storage
      .from(bucket)
      .createSignedUploadUrl(path)

    if (error) {
      return new Response(JSON.stringify({ error: error.message }), { status: 400 })
    }

    return new Response(JSON.stringify({
      signedUrl: data?.signedUrl,
      path,
      publicUrl: `${Deno.env.get('SUPABASE_URL')}/storage/v1/object/public/${bucket}/${path}`
    }), { status: 200 })
  } catch (err) {
    console.error('Unexpected error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), { status: 500 })
  }
})
