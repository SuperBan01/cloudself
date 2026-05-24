# 云己 CloudSelf

一个基于 SwiftUI + Supabase 构建的个人意识记录与社交分享应用。

> "生命的本质是记忆与连接，每一个 Token 都是不朽的碎片。"

## 项目结构

```
├── CloudSelf/                    # iOS 前端 (SwiftUI)
│   ├── CloudSelfApp.swift        # App 入口
│   ├── ContentView.swift         # 根视图（登录态判断）
│   ├── MainTabView.swift         # 底部 Tab 导航
│   ├── Models/
│   │   ├── User.swift            # 用户模型
│   │   ├── Post.swift            # 动态模型
│   │   ├── Comment.swift         # 评论模型
│   │   └── AIMemoryNode.swift    # AI 节点模型
│   ├── ViewModels/
│   │   ├── AuthViewModel.swift   # 认证逻辑
│   │   ├── FeedViewModel.swift   # 广场逻辑
│   │   └── ProfileViewModel.swift # 个人主页逻辑
│   ├── Views/
│   │   ├── Auth/
│   │   │   ├── LoginView.swift
│   │   │   └── RegisterView.swift
│   │   ├── Feed/
│   │   │   ├── FeedView.swift        # 广场页（公共意识流）
│   │   │   ├── StreamRowView.swift   # 动态卡片（含头像、图片、点赞、评论）
│   │   │   ├── PostDetailView.swift  # 动态详情与评论
│   │   │   └── NewPostView.swift     # 发布动态（支持图片）
│   │   └── Profile/
│   │       ├── ProfileView.swift     # 个人主页
│   │       ├── UserProfileView.swift # 他人主页（关注/动态）
│   │       ├── LifeContextView.swift # 意识 Token 时间轴
│   │       ├── EditProfileView.swift # 编辑资料
│   │       └── SettingsView.swift    # 设置页
│   └── Services/
│       └── CloudSelfAPI.swift    # Supabase API 客户端
│
└── Backend/                        # 后端 (Supabase Edge Functions)
    └── supabase/functions/
        ├── auth-hook/              # 新用户注册钩子
        ├── create-post/            # 发布动态（dual-write 到 posts + memory_tokens）
        ├── get-feed/               # 获取广场动态
        ├── get-user-posts/         # 获取个人动态
        ├── toggle-like/            # 点赞/取消点赞
        ├── create-comment/         # 发表评论
        ├── get-comments/           # 获取评论列表
        ├── follow-user/            # 关注/取消关注
        ├── memory-tokens/          # 记忆碎片 CRUD
        ├── connect-the-dots/       # 人生脉络生成
        ├── generate-memory-question/ # AI 记忆提问
        ├── upload-avatar/          # 头像上传
        ├── upload-image/           # 图片上传
        └── ...
```

## 已实现功能

### 认证
- 邮箱/密码登录与注册（Supabase Auth）
- 注册后自动创建用户资料（auth-hook trigger）
- 退出登录

### 广场（Feed）
- 公共意识流动态列表（实时从后端拉取）
- 每条动态显示：作者头像、昵称、生命天数、发布时间、文字内容、图片
- 点赞 / 取消点赞（实时更新计数）
- 评论（点击进入详情页，可查看和发表评论）
- 发布动态（文字 + 多图上传至 Supabase Storage）
- 点击头像或昵称 → 跳转到该用户主页
- 省略号菜单：关注 / 删除（自己的动态）

### 个人主页
- 头像、昵称、简介、格言展示
- 关注 / 粉丝 / 获赞统计
- 「已记录的意识 Token」计数与入口
- 「Connect the Dots」人生脉络入口
- 我的动态列表（可删除）
- 编辑资料（头像上传、修改昵称/简介/格言/生日）

### 他人主页
- 查看任意用户的资料与动态
- 关注 / 取消关注按钮
- 实时粉丝数更新

### 意识 Token（LifeContext）
- 记忆碎片时间轴（按日期排序）
- 发动态时自动同步写入 memory_tokens
- 左滑删除记忆碎片
- 统计数字实时刷新

### AI 功能
- 推荐关注 AI Nodes
- 记忆收集题库
- Connect the Dots 人生脉络生成

## 技术栈

| 层级 | 技术 |
|------|------|
| 前端 | SwiftUI, Combine, PhotosUI |
| 后端 | Supabase (PostgreSQL, Auth, Storage, Edge Functions) |
| 部署 | Supabase CLI + Deno Edge Functions |

## 运行方式

### 前端
1. 使用 Xcode 15+ 打开 `CloudSelf/CloudSelf.xcodeproj`
2. 确保已通过 SPM 添加 `supabase-swift` 依赖
3. 选择 iPhone 模拟器或真机，点击运行（⌘+R）

### 后端（本地开发）
```bash
cd Backend
supabase start          # 启动本地 Supabase
supabase functions serve # 本地运行 Edge Functions
```

### 部署 Edge Functions
```bash
cd Backend
supabase functions deploy
```

## 核心设计

### Dual-Write 同步
发动态时，`create-post` Edge Function 会同时写入：
- `posts` 表 → 广场 Feed 读取
- `memory_tokens` 表 → 个人页「意识 Token」读取

这样广场与个人页各读自己的表，数据自然同步。

### 作者信息扁平化
后端 Edge Function 返回动态时，将 Supabase join 得到的嵌套 `users` 对象扁平化为 `author_id`, `author_name`, `author_avatar`, `author_birth_date`，以匹配 Swift `Codable` 解码。

## License

MIT
