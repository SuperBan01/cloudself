# 云己 Backend 设计文档

## 技术栈

- **数据库**: Supabase (PostgreSQL)
- **认证**: Supabase Auth (支持邮箱、手机号、OAuth)
- **存储**: Supabase Storage (头像、图片、语音)
- **Edge Functions**: Deno (TypeScript)
- **实时**: Supabase Realtime (消息推送、动态更新)

---

## 数据库表结构

### 1. users (用户表)

```sql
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

-- 触发器：自动更新 updated_at
create or replace function update_updated_at_column()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger update_users_updated_at before update on users
  for each row execute function update_updated_at_column();
```

### 2. posts (动态/意识流表)

```sql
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

create trigger update_posts_updated_at before update on posts
  for each row execute function update_updated_at_column();
```

### 3. memory_tokens (记忆碎片表)

```sql
create type token_type as enum ('DIARY', 'VOICE', 'IMAGE', 'TEXT');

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
```

### 4. ai_nodes (AI 节点表)

```sql
create table ai_nodes (
  id uuid default gen_random_uuid() primary key,
  name text not null,
  initial text not null,
  version text,
  color text,
  description text,
  created_at timestamptz default now()
);

-- 用户与AI节点的连接关系
create table user_ai_nodes (
  user_id uuid references users(id) on delete cascade,
  node_id uuid references ai_nodes(id) on delete cascade,
  is_connected boolean default false,
  connected_at timestamptz,
  primary key (user_id, node_id)
);
```

### 5. likes (点赞表)

```sql
create table likes (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references users(id) on delete cascade,
  post_id uuid references posts(id) on delete cascade,
  created_at timestamptz default now(),
  unique(user_id, post_id)
);
```

### 6. follows (关注表)

```sql
create table follows (
  id uuid default gen_random_uuid() primary key,
  follower_id uuid references users(id) on delete cascade,
  following_id uuid references users(id) on delete cascade,
  created_at timestamptz default now(),
  unique(follower_id, following_id)
);
```

---

## Row Level Security (RLS) 策略

```sql
-- users 表
alter table users enable row level security;
create policy "Users can view all profiles"
  on users for select using (true);
create policy "Users can update own profile"
  on users for update using (auth.uid() = id);

-- posts 表
alter table posts enable row level security;
create policy "Posts are viewable by everyone"
  on posts for select using (true);
create policy "Users can insert own posts"
  on posts for insert with check (auth.uid() = user_id);
create policy "Users can update own posts"
  on posts for update using (auth.uid() = user_id);
create policy "Users can delete own posts"
  on posts for delete using (auth.uid() = user_id);

-- memory_tokens 表
alter table memory_tokens enable row level security;
create policy "Users can view own tokens"
  on memory_tokens for select using (auth.uid() = user_id);
create policy "Users can insert own tokens"
  on memory_tokens for insert with check (auth.uid() = user_id);
create policy "Users can delete own tokens"
  on memory_tokens for delete using (auth.uid() = user_id);
```

---

## Edge Functions 列表

| 函数名 | 路径 | 功能 |
|--------|------|------|
| `auth-hook` | `/functions/v1/auth-hook` | 用户注册后自动创建 users 记录 |
| `create-post` | `/functions/v1/create-post` | 创建动态，处理内容审核 |
| `toggle-like` | `/functions/v1/toggle-like` | 点赞/取消点赞，更新计数 |
| `follow-user` | `/functions/v1/follow-user` | 关注/取消关注 |
| `generate-memory-question` | `/functions/v1/generate-memory-question` | AI 生成记忆收集问题 |
| `connect-the-dots` | `/functions/v1/connect-the-dots` | 分析记忆碎片，生成人生脉络 |
| `upload-media` | `/functions/v1/upload-media` | 处理媒体上传，生成缩略图 |

---

## API 接口规范

### 认证

```swift
// 登录
let response = try await supabase.auth.signIn(
  email: email,
  password: password
)

// 注册
let response = try await supabase.auth.signUp(
  email: email,
  password: password,
  data: ["nickname": nickname]
)

// 第三方登录
let response = try await supabase.auth.signInWithOAuth(
  provider: .apple
)
```

### 用户资料

```swift
// 获取当前用户
let user = try await supabase
  .from("users")
  .select()
  .eq("id", value: userId)
  .single()
  .execute()
  .value

// 更新资料
let updated = try await supabase
  .from("users")
  .update(["nickname": newNickname, "bio": newBio])
  .eq("id", value: userId)
  .execute()
```

### 动态 (Feed)

```swift
// 获取广场动态
let posts = try await supabase
  .from("posts")
  .select("""
    id, content, images, likes_count, comments_count, reposts_count, created_at,
    users:user_id (id, nickname, avatar_url)
  """)
  .order("created_at", ascending: false)
  .limit(20)
  .execute()
  .value

// 发布动态
let post = try await supabase
  .from("posts")
  .insert(["user_id": userId, "content": content])
  .select()
  .single()
  .execute()
  .value
```

### 记忆碎片

```swift
// 获取记忆时间轴
let tokens = try await supabase
  .from("memory_tokens")
  .select()
  .eq("user_id", value: userId)
  .order("memory_date", ascending: false)
  .execute()
  .value

// 创建记忆碎片
let token = try await supabase
  .from("memory_tokens")
  .insert([
    "user_id": userId,
    "type": "DIARY",
    "content": content,
    "token_count": content.count,
    "tags": ["童年", "感官记忆"],
    "memory_date": "2024-10-12"
  ])
  .execute()
  .value
```

### 实时订阅

```swift
// 订阅新的广场动态
let channel = supabase.channel("public:posts")
let posts = channel.postgresChange(
  InsertAction.self,
  table: "posts"
)

await channel.subscribe()

for await post in posts {
  // 处理新动态
}
```

---

## 部署命令

```bash
# 登录 Supabase
supabase login

# 初始化项目（如果还没初始化）
supabase init

# 启动本地开发环境
supabase start

# 部署 Edge Functions
supabase functions deploy auth-hook
supabase functions deploy create-post
supabase functions deploy toggle-like
supabase functions deploy generate-memory-question
supabase functions deploy connect-the-dots

# 推送数据库迁移
supabase db push
```

---

## 环境变量

在 Supabase Dashboard → Settings → API 中获取：

```
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
```

iOS 项目中的 `SupabaseClient` 初始化：

```swift
import Supabase

let supabase = SupabaseClient(
  supabaseURL: URL(string: "https://your-project.supabase.co")!,
  supabaseKey: "your-anon-key"
)
```
