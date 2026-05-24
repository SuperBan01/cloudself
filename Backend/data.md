# 云己 Backend 数据需求文档

本文档从前端视角梳理整个项目需要后端提供的数据实体、字段及 API 接口。用于指导后端开发优先级和数据库设计。

---

## 1. 数据实体总览

| 实体 | 说明 | 优先级 |
|------|------|--------|
| `User` | 用户资料与统计数据 | P0 |
| `Post` | 广场动态/意识流 | P0 |
| `Like` | 点赞关系 | P0 |
| `Follow` | 关注关系 | P0 |
| `MemoryToken` | 记忆碎片（日记/语音/图片/文本） | P0 |
| `Question` | 记忆收集题库 | P1 |
| `Conversation` | AI 对话会话（记忆收集） | P1 |
| `Message` | 单条对话消息 | P1 |
| `ConnectInsight` | 人生脉络分析结果 | P1 |
| `Comment` | 动态评论 | P2 |
| `Repost` | 转发/引用 | P2 |
| `Notification` | 系统通知 | P2 |
| `MediaAsset` | 媒体资源（图片/语音）元数据 | P1 |

---

## 2. 实体详细定义

### 2.1 User（用户）

前端对应：`Models/User.swift`

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键，关联 Supabase Auth |
| `username` | string | 唯一用户名/账号 |
| `nickname` | string | 显示昵称 |
| `avatar_url` | string? | 头像 URL |
| `bio` | string | 个人简介 |
| `motto` | string | 格言/签名 |
| `birth_date` | date? | 出生日期，用于计算生命天数 |
| `followers_count` | int | 粉丝数（冗余计数） |
| `following_count` | int | 关注数（冗余计数） |
| `likes_count` | int | 获赞数（冗余计数） |
| `posts_count` | int | 发帖数（冗余计数） |
| `memory_tokens_count` | int | 意识 Token 数（冗余计数） |
| `created_at` | timestamp | 注册时间 |
| `updated_at` | timestamp | 资料更新时间 |

**后端需提供的接口：**
- `GET /users/:id` — 获取用户公开资料
- `GET /users/me` — 获取当前用户完整资料
- `PATCH /users/me` — 更新资料（nickname, bio, motto, avatar_url, birth_date）
- `POST /users/me/avatar` — 上传头像（返回 URL）

---

### 2.2 Post（动态）

前端对应：`Models/Post.swift`，用于 Feed 广场和个人主页

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `user_id` | UUID | 作者 ID |
| `content` | text | 文本内容 |
| `images` | string[] | 图片 URL 列表 |
| `likes_count` | int | 点赞数（冗余） |
| `comments_count` | int | 评论数（冗余） |
| `reposts_count` | int | 转发数（冗余） |
| `created_at` | timestamp | 创建时间 |
| `updated_at` | timestamp | 更新时间 |

**关联数据：** 查询时需返回作者信息（`author_id`, `author_name`, `author_avatar`）

**后端需提供的接口：**
- `GET /posts?cursor=&limit=20` — 广场动态列表（时间倒序，游标分页）
- `GET /users/:id/posts` — 指定用户的动态列表
- `POST /posts` — 创建动态（已有 Edge Function）
- `DELETE /posts/:id` — 删除自己的动态

---

### 2.3 Like（点赞）

前端对应：`FeedView.toggleLike()`，`Post.isLiked`

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `user_id` | UUID | 点赞用户 |
| `post_id` | UUID | 被点赞动态 |
| `created_at` | timestamp | 点赞时间 |

**约束：** `unique(user_id, post_id)`

**后端需提供的接口：**
- `POST /posts/:id/like` — 点赞/取消点赞（已有 Edge Function `toggle-like`）
- 查询 Post 列表时，需返回当前用户是否已点赞（`isLiked` 字段）

---

### 2.4 Follow（关注）

前端对应：`ProfileView` 中的关注/粉丝数，`StatItem`

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `follower_id` | UUID | 关注者 |
| `following_id` | UUID | 被关注者 |
| `created_at` | timestamp | 关注时间 |

**约束：** `unique(follower_id, following_id)`

**后端需提供的接口：**
- `POST /users/:id/follow` — 关注/取消关注
- `GET /users/:id/followers` — 粉丝列表
- `GET /users/:id/following` — 关注列表
- 查询用户资料时返回 `is_followed_by_me` 布尔值

---

### 2.5 MemoryToken（记忆碎片）

前端对应：`Models/MemoryToken.swift`，用于 `LifeContextView`、`ConnectTheDotsView`、`MemoryCollectionView`

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `user_id` | UUID | 所属用户 |
| `type` | enum | DIARY / VOICE / IMAGE / TEXT |
| `content` | text | 文本内容或描述 |
| `media_url` | string? | 语音/图片的存储 URL |
| `token_count` | int | 估算的 Token 数量（字数或音频时长换算） |
| `tags` | string[] | 标签数组 |
| `memory_date` | date | 记忆发生日期（用户可自选，不一定是创建时间） |
| `created_at` | timestamp | 创建时间 |

**后端需提供的接口：**
- `GET /memory_tokens?user_id=` — 获取用户的记忆时间轴（按 memory_date 倒序）
- `POST /memory_tokens` — 创建记忆碎片
- `DELETE /memory_tokens/:id` — 删除记忆碎片
- `GET /memory_tokens/stats` — 返回统计（memoryFragments 数、awarenessTokens 总数）

---

### 2.6 Question（题库）

前端对应：`MemoryCollectionView` 中的引导问题，`generate-memory-question` Edge Function

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `category` | string | 分类（如：童年往事、成长里程碑、情感与关系、感官与体验） |
| `question` | text | 问题文本 |
| `sort_order` | int | 排序权重 |

**后端需提供的接口：**
- `GET /questions?category=` — 按分类获取题库（已有 Edge Function）
- `POST /questions/daily` — 返回今日推荐问题（随机抽取，排除已回答）

---

### 2.7 Conversation & Message（AI 对话会话）

前端对应：`MemoryCollectionView` 中的聊天界面，`Models/ChatMessage.swift`

**Conversation**
| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `user_id` | UUID | 所属用户 |
| `title` | string | 会话标题（如"童年往事收集"） |
| `category` | string | 对应题库分类 |
| `created_at` | timestamp | 创建时间 |

**Message**
| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `conversation_id` | UUID | 所属会话 |
| `role` | enum | ai / user |
| `content` | text | 消息内容 |
| `actions` | json? | 可选的快捷操作按钮（如"下一题"、"暂存"） |
| `created_at` | timestamp | 发送时间 |

**后端需提供的接口：**
- `GET /conversations` — 用户的会话列表
- `GET /conversations/:id/messages` — 获取会话消息历史
- `POST /conversations/:id/messages` — 发送用户消息，AI 回复（可对接 LLM）
- `POST /conversations` — 新建会话

---

### 2.8 ConnectInsight（人生脉络分析）

前端对应：`ConnectTheDotsView`

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `user_id` | UUID | 所属用户 |
| `total_nodes` | int | 记忆节点总数 |
| `connections` | json | 节点间的连接关系数组 |
| `timeline` | json | 时间轴节点列表 |
| `insights` | string[] | 洞察文本数组 |
| `generated_at` | timestamp | 生成时间 |

**后端需提供的接口：**
- `POST /connect-the-dots` — 分析记忆碎片并生成脉络（已有 Edge Function）
- `GET /connect-the-dots/latest` — 获取最新分析结果

---

### 2.9 Comment（评论）

前端对应：`Post.commentsCount`（当前前端未实现评论页面，但 Model 已预留）

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `post_id` | UUID | 所属动态 |
| `user_id` | UUID | 评论者 |
| `content` | text | 评论内容 |
| `parent_id` | UUID? | 回复的评论 ID（支持二级评论） |
| `created_at` | timestamp | 创建时间 |

**后端需提供的接口：**
- `GET /posts/:id/comments` — 获取评论列表
- `POST /posts/:id/comments` — 发表评论
- `DELETE /comments/:id` — 删除评论

---

### 2.10 Repost（转发）

前端对应：`Post.repostsCount`（当前未实现）

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `user_id` | UUID | 转发者 |
| `post_id` | UUID | 被转发动态 |
| `quote_content` | text? | 引用时附加的文字 |
| `created_at` | timestamp | 创建时间 |

---

### 2.11 Notification（通知）

前端对应：暂无对应 View，但个人页需要红点提示

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `user_id` | UUID | 接收者 |
| `type` | enum | like / follow / comment / mention / system |
| `actor_id` | UUID? | 触发者（谁点了赞/关注了） |
| `target_id` | UUID? | 关联对象（哪条动态被点赞） |
| `content` | text? | 通知文案 |
| `is_read` | boolean | 是否已读 |
| `created_at` | timestamp | 创建时间 |

**后端需提供的接口：**
- `GET /notifications` — 通知列表
- `PATCH /notifications/:id/read` — 标记已读
- `GET /notifications/unread_count` — 未读数

---

### 2.12 MediaAsset（媒体资源）

前端对应：`MemoryCollectionView` 的照片/语音按钮，`NewPostView` 的图片上传

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | UUID | 主键 |
| `user_id` | UUID | 上传者 |
| `type` | enum | image / voice |
| `url` | string | 存储 URL |
| `size` | int | 文件大小（字节） |
| `duration` | int? | 语音时长（秒） |
| `created_at` | timestamp | 上传时间 |

**后端需提供的接口：**
- `POST /upload/presigned` — 获取预签名上传 URL（直传 Supabase Storage）
- `POST /upload/confirm` — 上传完成后确认，写入 MediaAsset 记录

---

## 3. 按前端页面梳理数据需求

### 3.1 登录注册页（AuthView）

- **已有：** Supabase Auth 登录/注册
- **需要：**
  - 登录成功后 `GET /users/me` 拉取完整资料
  - auth-hook 自动创建 users 记录（已有 Edge Function）

### 3.2 广场首页（FeedView）

- **已有：** `loadMockData()` 硬编码数据
- **需要后端接口：**
  - `GET /posts?cursor=&limit=20` — 动态列表（含作者信息、当前用户是否点赞）
  - `POST /posts` — 发布动态（已有 Edge Function）
  - `POST /posts/:id/like` — 点赞（已有 Edge Function）
  - `GET /ai_nodes?featured=true` — 首页顶部 AI 节点展示（目前 FeedViewModel 里混了 aiNodes，建议独立接口）

### 3.3 个人主页（ProfileView）

- **需要后端接口：**
  - `GET /users/:id` — 用户公开资料
  - `GET /users/:id/posts` — 用户动态列表
  - `GET /users/:id/followers` / `following` — 关注/粉丝列表（点击数字进入）
  - `POST /users/:id/follow` — 关注/取消关注

### 3.4 编辑资料（EditProfileView）

- **需要后端接口：**
  - `PATCH /users/me` — 更新 nickname, bio, motto
  - `POST /users/me/avatar` — 头像上传

### 3.5 人生上下文（LifeContextView）

- **需要后端接口：**
  - `GET /memory_tokens?user_id=me` — 记忆时间轴
  - `GET /memory_tokens/stats` — 统计数据（memoryFragments, awarenessTokens）
  - `POST /memory_tokens` — 快速记录记忆（底部输入栏）

### 3.6 记忆收集（MemoryCollectionView）

- **已有：** `generate-memory-question` Edge Function 返回问题
- **需要后端接口：**
  - `GET /questions/daily` 或 `POST /conversations` + `GET /conversations/:id/messages`
  - `POST /memory_tokens` — 将用户回答保存为记忆碎片

### 3.7 Connect the Dots（ConnectTheDotsView）

- **已有：** `connect-the-dots` Edge Function
- **需要后端接口：**
  - `GET /memory_tokens?user_id=me` — 获取所有记忆碎片
  - `POST /connect-the-dots` — 生成分析（已有）
  - `GET /connect-the-dots/latest` — 获取缓存的最新分析结果

### 3.8 设置页（SettingsView）

- 大部分为本地设置（深色模式、通知开关）
- **需要后端接口：**
  - `POST /auth/logout` — 退出登录
  - `DELETE /users/me/cache` — 清除服务器缓存（可选）

---

## 4. 缺失的后端能力（Gap Analysis）

| 缺失项 | 影响范围 | 建议方案 |
|--------|----------|----------|
| 评论系统 | Post.commentsCount 有字段但无实现 | 新增 `comments` 表 + `POST /posts/:id/comments` |
| 转发系统 | Post.repostsCount 有字段但无实现 | 新增 `reposts` 表，或复用 posts 表的 `parent_id` |
| 关注/取关接口 | backend.md 有表，但无 Edge Function | 新增 `follow-user` Edge Function |
| 通知系统 | 无对应 View，但个人页需要红点 | 新增 `notifications` 表 + Realtime 推送 |
| 媒体上传 | 前端有照片/语音按钮 | 新增 `upload-media` Edge Function 或预签名 URL |
| AI 对话持久化 | MemoryCollectionView 目前是本地状态 | 新增 `conversations` + `messages` 表 |
| 广场动态分页 | FeedView 目前无分页逻辑 | posts 查询需支持 cursor/limit 分页 |
| 搜索 | 无搜索页面 | 未来可扩展 `GET /search?q=` |

---

## 5. 推荐的开发优先级

### Phase 1 — MVP 核心（立即需要）
1. `users` 表 + 注册 Hook（已有）
2. `posts` 表 + 创建/列表/点赞（create-post, toggle-like 已有）
3. `memory_tokens` 表 + CRUD
4. `users/me` 资料查询与更新
5. `follows` 表 + 关注接口

### Phase 2 — 体验完善（1-2 周内）
1. 广场动态分页 + `isLiked` 状态
2. 记忆收集对话持久化（conversations, messages）
3. `connect-the-dots` 缓存结果
4. 媒体上传（头像、动态图片、语音）

### Phase 3 — 社交扩展（后续迭代）
1. 评论系统
2. 转发/引用
3. 通知系统 + Realtime 推送
4. 搜索
