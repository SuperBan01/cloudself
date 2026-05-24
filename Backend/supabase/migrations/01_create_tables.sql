-- ============================================================
-- 01_create_tables.sql
-- 创建所有表和枚举类型
-- ============================================================

-- 枚举类型
create type token_type as enum ('DIARY', 'VOICE', 'IMAGE', 'TEXT');
create type notification_type as enum ('like', 'follow', 'comment', 'mention', 'system');
create type media_type as enum ('image', 'voice');

-- 1. users（用户资料表，关联 Supabase Auth）
create table users (
  id uuid references auth.users on delete cascade primary key,
  username text unique not null,
  nickname text,
  avatar_url text,
  bio text default '这个人很懒，什么都没写',
  motto text default '生命的本质是记忆与连接，每一个 Token 都是不朽的碎片。',
  birth_date date,
  followers_count int default 0,
  following_count int default 0,
  likes_count int default 0,
  posts_count int default 0,
  memory_tokens_count int default 0,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- 2. posts（动态/意识流表）
create table posts (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references users(id) on delete cascade not null,
  content text not null,
  images text[] default '{}',
  likes_count int default 0,
  comments_count int default 0,
  reposts_count int default 0,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- 3. likes（点赞表）
create table likes (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references users(id) on delete cascade,
  post_id uuid references posts(id) on delete cascade,
  created_at timestamptz default now(),
  unique(user_id, post_id)
);

-- 4. follows（关注表）
create table follows (
  id uuid default gen_random_uuid() primary key,
  follower_id uuid references users(id) on delete cascade,
  following_id uuid references users(id) on delete cascade,
  created_at timestamptz default now(),
  unique(follower_id, following_id)
);

-- 5. memory_tokens（记忆碎片表）
create table memory_tokens (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references users(id) on delete cascade not null,
  type token_type default 'TEXT',
  content text not null,
  media_url text,
  token_count int default 0,
  tags text[] default '{}',
  memory_date date,
  created_at timestamptz default now()
);

-- 6. questions（记忆收集题库表）
create table questions (
  id uuid default gen_random_uuid() primary key,
  category text not null,
  question text not null,
  sort_order int default 0,
  created_at timestamptz default now()
);

-- 7. conversations（AI 对话会话表）
create table conversations (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references users(id) on delete cascade not null,
  title text,
  category text,
  created_at timestamptz default now()
);

-- 8. messages（单条对话消息表）
create table messages (
  id uuid default gen_random_uuid() primary key,
  conversation_id uuid references conversations(id) on delete cascade not null,
  role text not null check (role in ('ai', 'user')),
  content text not null,
  actions jsonb,
  created_at timestamptz default now()
);

-- 9. comments（评论表，预留）
create table comments (
  id uuid default gen_random_uuid() primary key,
  post_id uuid references posts(id) on delete cascade not null,
  user_id uuid references users(id) on delete cascade not null,
  content text not null,
  parent_id uuid references comments(id) on delete cascade,
  created_at timestamptz default now()
);

-- 10. notifications（通知表，预留）
create table notifications (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references users(id) on delete cascade not null,
  type notification_type not null,
  actor_id uuid references users(id) on delete cascade,
  target_id uuid,
  content text,
  is_read boolean default false,
  created_at timestamptz default now()
);

-- 11. media_assets（媒体资源元数据表，预留）
create table media_assets (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references users(id) on delete cascade not null,
  type media_type not null,
  url text not null,
  size int default 0,
  duration int,
  created_at timestamptz default now()
);
