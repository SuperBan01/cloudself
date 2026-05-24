-- 修复 comments 表缺少 RLS 策略导致评论无法写入的问题
-- 在 Supabase Dashboard → SQL Editor 中执行

alter table comments enable row level security;

create policy "Comments are viewable by everyone"
  on comments for select
  using (true);

create policy "Users can insert own comments"
  on comments for insert
  with check (auth.uid() = user_id);

create policy "Users can delete own comments"
  on comments for delete
  using (auth.uid() = user_id);
