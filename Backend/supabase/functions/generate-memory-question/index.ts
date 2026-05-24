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
    const { category, previousQuestions = [] } = body

    let query = supabaseClient.from('questions').select('question, category')

    if (category) {
      query = query.eq('category', category)
    }

    const { data: questions, error } = await query

    if (error) {
      return new Response(JSON.stringify({ error: error.message }), { status: 400 })
    }

    const pool = questions?.map((q: any) => q.question) ?? []
    const available = pool.filter((q: string) => !previousQuestions.includes(q))

    const question = available.length > 0
      ? available[Math.floor(Math.random() * available.length)]
      : pool[Math.floor(Math.random() * pool.length)]

    const selectedCategory = category ?? questions?.[0]?.category ?? '随机探索'

    return new Response(JSON.stringify({
      question,
      category: selectedCategory,
      greeting: '你好呀！我是云云，很高兴能陪你一起记录生命中的闪光时刻。每一个平凡的日子，都是未来最珍贵的数字遗产。'
    }), { status: 200 })
  } catch (err) {
    console.error('Unexpected error:', err)
    return new Response(JSON.stringify({ error: 'Internal server error' }), { status: 500 })
  }
})
