# 云己 Supabase 后端部署指南

这份文档会一步一步教你把云己的后端跑起来。

---

## 1. 你需要什么

- 一个 [Supabase](https://supabase.com) 账号（免费额度够用）
- 安装好 [Supabase CLI](https://supabase.com/docs/guides/cli)
- 安装好 [Deno](https://deno.land/)（Edge Functions 需要）
- Xcode + Swift（前端对接）

---

## 2. 创建 Supabase 项目

1. 打开 [supabase.com](https://supabase.com)，用 GitHub 登录
2. 点击 **New Project**，取个名字（比如 `cloudself`）
3. 选一个离你近的 Region（推荐 `ap-southeast-1` 新加坡，国内访问快）
4. 等几分钟，项目创建完成后进入 Dashboard

**记下这三个值**（Settings → API）：
- `Project URL`：`https://uklmfxwzdipzkkkorzga.supabase.co`
- `anon public`：`eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVrbG1meHd6ZGlwemtra29yemdhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkyNzk2NDIsImV4cCI6MjA5NDg1NTY0Mn0.hjGKEnnK6fFXJpFqBHjM_iSi1rCSRneiISSISUTTS2A`
- `service_role secret`：`eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVrbG1meHd6ZGlwemtra29yemdhIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc3OTI3OTY0MiwiZXhwIjoyMDk0ODU1NjQyfQ.cmCmPQsYZ-awREo-bBXia4SKcJLQGBrNj3BxJXwaDfE`（**不要暴露到前端**）

---

## 3. 执行数据库 Migration（建表）

进入 Supabase Dashboard → **SQL Editor** → **New query**，按顺序执行下面 3 个文件里的 SQL：

```
migrations/
├── 01_create_tables.sql      -- 建表 + 枚举类型
├── 02_triggers_rls.sql       -- 触发器 + RPC函数 + RLS策略
└── 03_seed_data.sql          -- 题库种子数据
```

> **注意**：必须按 `01 → 02 → 03` 顺序执行，因为 02 依赖 01 创建的表。

执行完以后，点击左侧 **Table Editor** 应该能看到所有表都已经创建好了。

---

## 4. 部署 Edge Functions

### 4.1 本地初始化

```bash
# 登录 Supabase
supabase login

# 进入本项目目录（如果还没的话，新建一个文件夹）
cd ~/Desktop/云己/Backend/supabase

# 初始化（如果是第一次）
supabase init

# 链接到你的远程项目
supabase link --project-ref uklmfxwzdipzkkkorzga
```

### 4.2 部署函数

```bash
# 逐个部署（每次修改后都要重新部署）
supabase functions deploy auth-hook
supabase functions deploy create-post
supabase functions deploy toggle-like
supabase functions deploy follow-user
supabase functions deploy get-feed
supabase functions deploy get-user-posts
supabase functions deploy update-profile
supabase functions deploy upload-avatar
supabase functions deploy memory-tokens
supabase functions deploy generate-memory-question
supabase functions deploy connect-the-dots
supabase functions deploy get-notifications
supabase functions deploy mark-notification-read
```

部署成功后，在 Supabase Dashboard → **Edge Functions** 里能看到所有函数。

### 4.3 设置环境变量

有些函数需要 `SUPABASE_SERVICE_ROLE_KEY`，在 Dashboard → **Project Settings** → **Edge Functions** → **Environment Variables** 里添加：

```
SUPABASE_URL=https://uklmfxwzdipzkkkorzga.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVrbG1meHd6ZGlwemtra29yemdhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkyNzk2NDIsImV4cCI6MjA5NDg1NTY0Mn0.hjGKEnnK6fFXJpFqBHjM_iSi1rCSRneiISSISUTTS2A
SUPABASE_SERVICE_ROLE_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVrbG1meHd6ZGlwemtra29yemdhIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc3OTI3OTY0MiwiZXhwIjoyMDk0ODU1NjQyfQ.cmCmPQsYZ-awREo-bBXia4SKcJLQGBrNj3BxJXwaDfE
```

---

## 5. 配置 Auth Hook（自动创建用户资料）

1. 进入 Dashboard → **Authentication** → **Hooks**
2. 找到 **Insert** 钩子，勾选启用
3. 在 **HTTP Request** 里填入：
   - URL：`https://uklmfxwzdipzkkkorzga.supabase.co/functions/v1/auth-hook`
   - Method：`POST`
   - Headers 添加：`Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVrbG1meHd6ZGlwemtra29yemdhIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc3OTI3OTY0MiwiZXhwIjoyMDk0ODU1NjQyfQ.cmCmPQsYZ-awREo-bBXia4SKcJLQGBrNj3BxJXwaDfE`
4. 保存

这样新用户注册时，会自动在 `users` 表里创建一条记录。

---

## 6. 配置 Storage（头像上传）

1. 进入 Dashboard → **Storage** → **New bucket**
2. 创建一个叫 `public` 的 bucket
3. 在 bucket 的 **Policies** 里添加：
   - `SELECT` 策略：`true`（所有人可读）
   - `INSERT` 策略：`auth.uid() = owner`（登录用户可上传）

---

## 7. iOS 前端对接

### 7.1 安装 supabase-swift

在 Xcode 里：
1. File → Add Packages
2. 搜索 `https://github.com/supabase/supabase-swift`
3. 选择 `Supabase` 包，添加到你的 target

### 7.2 把 CloudSelfAPI.swift 拖进项目

把 `ios-client/CloudSelfAPI.swift` 拖进 `CloudSelf/CloudSelf/Services/`（没有 Services 文件夹就新建一个）。

### 7.3 替换配置

打开 `CloudSelfAPI.swift`，把这两行换成你自己的：

```swift
private let supabaseURL = URL(string: "https://uklmfxwzdipzkkkorzga.supabase.co")!
private let supabaseKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVrbG1meHd6ZGlwemtra29yemdhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkyNzk2NDIsImV4cCI6MjA5NDg1NTY0Mn0.hjGKEnnK6fFXJpFqBHjM_iSi1rCSRneiISSISUTTS2A"
```

### 7.4 接入登录流程

在 `AuthViewModel.swift` 里，把 `login()` 和 `register()` 的 mock 逻辑替换成真实调用：

```swift
import Supabase

let supabase = SupabaseClient(
    supabaseURL: URL(string: "https://uklmfxwzdipzkkkorzga.supabase.co")!,
    supabaseKey: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVrbG1meHd6ZGlwemtra29yemdhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkyNzk2NDIsImV4cCI6MjA5NDg1NTY0Mn0.hjGKEnnK6fFXJpFqBHjM_iSi1rCSRneiISSISUTTS2A"
)

// 登录
func login() async {
    do {
        let response = try await supabase.auth.signIn(
            email: loginUsername,
            password: loginPassword
        )
        // 登录成功后，调用 Edge Function 获取用户资料
        let user = try await CloudSelfAPI.shared.getCurrentUser()
        await MainActor.run {
            self.currentUser = user
            self.isAuthenticated = true
        }
    } catch {
        await MainActor.run {
            self.errorMessage = error.localizedDescription
        }
    }
}

// 注册
func register() async {
    do {
        let response = try await supabase.auth.signUp(
            email: registerUsername,
            password: registerPassword,
            data: ["nickname": registerNickname]
        )
        // auth-hook 会自动创建 users 记录
        await MainActor.run {
            self.isAuthenticated = true
        }
    } catch {
        await MainActor.run {
            self.errorMessage = error.localizedDescription
        }
    }
}
```

### 7.5 接入广场动态

在 `FeedViewModel.swift` 里替换 `loadMockData()`：

```swift
func loadFeed() async {
    isLoading = true
    do {
        let response = try await CloudSelfAPI.shared.getFeed()
        await MainActor.run {
            self.posts = response.posts
            self.isLoading = false
        }
    } catch {
        await MainActor.run {
            self.isLoading = false
        }
    }
}
```

---

## 8. 测试 Checklist

| 功能 | 测试步骤 | 预期结果 |
|------|----------|----------|
| 注册 | 新邮箱注册 | Dashboard `users` 表出现新记录 |
| 登录 | 用注册的账号登录 | 进入广场页，拿到 JWT |
| 发布动态 | 在广场页点击发布 | `posts` 表新增一条记录 |
| 点赞 | 点击动态下的赞 | `likes` 表新增，`posts.likes_count` +1 |
| 关注 | 进入他人主页点击关注 | `follows` 表新增，双方计数器更新 |
| 记忆碎片 | 在 LifeContext 输入记忆 | `memory_tokens` 表新增 |
| 记忆题库 | 进入记忆收集页 | 后端返回随机问题 |
| 头像上传 | 编辑资料页换头像 | Storage `public/avatars/` 下出现文件 |

---

## 9. 常见问题

**Q: Edge Function 部署报错 `Unauthorized`**
A: 检查环境变量 `SUPABASE_ANON_KEY` 和 `SUPABASE_SERVICE_ROLE_KEY` 是否设置正确。

**Q: 前端请求返回 401**
A: 确保 `CloudSelfAPI.swift` 里的 `authToken` 能正确拿到当前用户的 JWT。可以用 `supabase.auth.session.accessToken`。

**Q: 数据库表没有数据**
A: 检查 SQL migration 是否按顺序执行，特别是 `013_functions_triggers.sql` 里的触发器。

**Q: 头像上传成功但前端看不到**
A: 检查 Storage bucket `public` 的 RLS policy 是否允许 `SELECT`。

---

## 10. 文件结构总览

```
supabase/
├── README.md                           # 本文件
├── migrations/
│   ├── 01_create_tables.sql            # 所有表 + 枚举类型
│   ├── 02_triggers_rls.sql             # 触发器 + RPC函数 + RLS策略
│   └── 03_seed_data.sql                # 题库种子数据（基于Memory.md）
├── functions/
│   ├── auth-hook/                      # 注册后自动创建用户
│   ├── create-post/                    # 发布动态
│   ├── toggle-like/                    # 点赞/取消点赞
│   ├── follow-user/                    # 关注/取消关注
│   ├── get-feed/                       # 广场动态列表（分页）
│   ├── get-user-posts/                 # 用户动态列表（分页）
│   ├── update-profile/                 # 更新用户资料
│   ├── upload-avatar/                  # 获取头像上传 URL
│   ├── memory-tokens/                  # 记忆碎片 CRUD
│   ├── generate-memory-question/       # 随机生成记忆问题
│   ├── connect-the-dots/               # 分析记忆脉络
│   ├── get-notifications/              # 通知列表
│   └── mark-notification-read/         # 标记通知已读
└── ios-client/
    └── CloudSelfAPI.swift              # iOS API 封装
```

---

下一步：跑通登录和广场动态后，可以继续接 `memory-tokens` 和 `connect-the-dots`，实现完整的数字永生体验。
