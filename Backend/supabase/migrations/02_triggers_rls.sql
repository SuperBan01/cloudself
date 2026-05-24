-- ============================================================
-- 02_triggers_rls.sql
-- 触发器、RPC 计数器函数、RLS 策略
-- ============================================================

-- --------------------------------------------------
-- 通用：自动更新 updated_at
-- --------------------------------------------------
create or replace function update_updated_at_column()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger update_users_updated_at
  before update on users for each row execute function update_updated_at_column();

create trigger update_posts_updated_at
  before update on posts for each row execute function update_updated_at_column();

-- --------------------------------------------------
-- 计数器 RPC 函数
-- --------------------------------------------------

create or replace function increment_likes_count(post_id uuid)
returns void as $$ begin
  update posts set likes_count = likes_count + 1 where id = post_id;
end; $$ language plpgsql;

create or replace function decrement_likes_count(post_id uuid)
returns void as $$ begin
  update posts set likes_count = likes_count - 1 where id = post_id;
end; $$ language plpgsql;

create or replace function increment_posts_count(user_id uuid)
returns void as $$ begin
  update users set posts_count = posts_count + 1 where id = user_id;
end; $$ language plpgsql;

create or replace function increment_memory_tokens_count(user_id uuid)
returns void as $$ begin
  update users set memory_tokens_count = memory_tokens_count + 1 where id = user_id;
end; $$ language plpgsql;

create or replace function increment_followers_count(user_id uuid)
returns void as $$ begin
  update users set followers_count = followers_count + 1 where id = user_id;
end; $$ language plpgsql;

create or replace function decrement_followers_count(user_id uuid)
returns void as $$ begin
  update users set followers_count = followers_count - 1 where id = user_id;
end; $$ language plpgsql;

create or replace function increment_following_count(user_id uuid)
returns void as $$ begin
  update users set following_count = following_count + 1 where id = user_id;
end; $$ language plpgsql;

create or replace function decrement_following_count(user_id uuid)
returns void as $$ begin
  update users set following_count = following_count - 1 where id = user_id;
end; $$ language plpgsql;

create or replace function increment_comments_count(post_id uuid)
returns void as $$ begin
  update posts set comments_count = comments_count + 1 where id = post_id;
end; $$ language plpgsql;

-- --------------------------------------------------
-- Auth Hook：新用户注册后自动创建 users 记录
-- --------------------------------------------------
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.users (id, username, nickname)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'username', split_part(new.email, '@', 1), 'user'),
    coalesce(new.raw_user_meta_data->>'nickname', '云己用户')
  );
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- --------------------------------------------------
-- RLS 策略
-- --------------------------------------------------

alter table users enable row level security;
alter table posts enable row level security;
alter table likes enable row level security;
alter table follows enable row level security;
alter table memory_tokens enable row level security;
alter table questions enable row level security;
alter table conversations enable row level security;
alter table messages enable row level security;
alter table comments enable row level security;
alter table notifications enable row level security;
alter table media_assets enable row level security;

-- users
create policy "Users can view all profiles" on users for select using (true);
create policy "Users can update own profile" on users for update using (auth.uid() = id);

-- posts
create policy "Posts are viewable by everyone" on posts for select using (true);
create policy "Users can insert own posts" on posts for insert with check (auth.uid() = user_id);
create policy "Users can update own posts" on posts for update using (auth.uid() = user_id);
create policy "Users can delete own posts" on posts for delete using (auth.uid() = user_id);

-- likes
create policy "Likes are viewable by everyone" on likes for select using (true);
create policy "Users can insert own likes" on likes for insert with check (auth.uid() = user_id);
create policy "Users can delete own likes" on likes for delete using (auth.uid() = user_id);

-- follows
create policy "Follows are viewable by everyone" on follows for select using (true);
create policy "Users can insert own follows" on follows for insert with check (auth.uid() = follower_id);
create policy "Users can delete own follows" on follows for delete using (auth.uid() = follower_id);

-- memory_tokens
create policy "Users can view own tokens" on memory_tokens for select using (auth.uid() = user_id);
create policy "Users can insert own tokens" on memory_tokens for insert with check (auth.uid() = user_id);
create policy "Users can update own tokens" on memory_tokens for update using (auth.uid() = user_id);
create policy "Users can delete own tokens" on memory_tokens for delete using (auth.uid() = user_id);

-- conversations
create policy "Users can view own conversations" on conversations for select using (auth.uid() = user_id);
create policy "Users can insert own conversations" on conversations for insert with check (auth.uid() = user_id);
create policy "Users can delete own conversations" on conversations for delete using (auth.uid() = user_id);

-- messages
create policy "Users can view messages in own conversations" on messages for select using (
  conversation_id in (select id from conversations where user_id = auth.uid())
);
create policy "Users can insert messages to own conversations" on messages for insert with check (
  conversation_id in (select id from conversations where user_id = auth.uid())
);

-- notifications
create policy "Users can view own notifications" on notifications for select using (auth.uid() = user_id);
create policy "Users can update own notifications" on notifications for update using (auth.uid() = user_id);
