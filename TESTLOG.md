# 云己 iOS App 测试日志

## 测试环境
- **设备**: iPhone (真机)
- **Xcode Version**: 最新稳定版
- **iOS Target**: 16.0+
- **Supabase Project**: uklmfxwzdipzkkkorzga
- **Backend**: Supabase (PostgreSQL + Edge Functions)

---

## 2026-05-21 测试记录

### 1. 编译问题

#### 问题: `No such module 'Supabase'`
- **原因**: SPM 包已添加但未 Link 到 App Target
- **解决**: Xcode → Target → General → Frameworks, Libraries, and Embedded Content → 添加 Supabase
- **状态**: ✅ 已解决

#### 问题: `'supabaseURL' is inaccessible due to 'internal' protection level`
- **原因**: supabase-swift v2 中 `supabaseURL` 和 `supabaseKey` 为 internal
- **解决**: 在 `CloudSelfAPI` 中单独存储 URL 和 Key 为私有属性
- **状态**: ✅ 已解决

#### 问题: `Type 'Any' cannot conform to 'Encodable'`
- **原因**: `[String: Any]` 传给 `.update()` 不满足 `Encodable` 约束
- **解决**: 创建 `ProfileUpdate` struct 实现 `Encodable`
- **状态**: ✅ 已解决

#### 问题: `Cannot convert return expression of type 'Void' to return type 'User'`
- **原因**: `.execute()` 泛型类型推断失败，默认推断为 `Void`
- **解决**: 显式声明类型 `let user: User = ... .execute().value`
- **状态**: ✅ 已解决

---

### 2. 登录/注册问题

#### 问题: 登录报错 "the data couldn't be read because it is missing"
- **原因**: Swift 模型使用 camelCase，Supabase 返回 snake_case，且没有设置 keyDecodingStrategy
- **解决**: 为 `User`、`MemoryToken`、`Post` 模型添加 `CodingKeys` 显式映射字段名
- **状态**: ✅ 已解决

#### 问题: 登录报错 "the data couldn't be read because it isn't in the correct format"
- **原因**: Supabase `DATE` 类型返回 `"YYYY-MM-DD"`，`TIMESTAMPTZ` 返回 ISO8601 字符串，Swift `Date` 默认解码器无法解析
- **解决**: 将所有模型中的 `Date` 属性改为 `String`，在视图层手动解析日期格式
- **状态**: ✅ 已解决

#### 问题: 注册后需要确认邮箱
- **原因**: Supabase Auth 默认开启 Email Confirmation
- **解决**: Supabase Dashboard → Authentication → Providers → Email → 关闭 Confirm email
- **状态**: ✅ 已解决

---

### 3. UI 调整

#### 调整: 个人页右上角菜单按钮位置
- **问题**: 按钮与屏幕顶端齐平，被刘海/灵动岛遮挡，无法点击
- **解决**: `headerSection` 的 top padding 从 16 增加到 52
- **状态**: ✅ 已完成

#### 调整: 删除个人页 UID 显示
- **状态**: ✅ 已完成

#### 调整: 编辑资料页增加出生日期
- **实现**: 添加 `DatePicker`，支持滚轮选择日期
- **状态**: ✅ 已完成

#### 调整: 头像上传
- **实现**: 集成 `PhotosPicker`，通过 `upload-avatar` Edge Function 上传至 Supabase Storage
- **状态**: ✅ 已完成

#### 调整: 简介修改可见性
- **问题**: 修改简介后个人页看不到变化
- **解决**: `mottoSection` 优先显示 `bio`（简介），为空时回退显示 `motto`（格言）
- **状态**: ✅ 已完成

#### 调整: 注册输入框默认邮箱
- **实现**: 占位符改为"邮箱"，图标改为 `envelope`，启用邮箱键盘
- **状态**: ✅ 已完成

#### 调整: 广场页生命天数动态计算
- **实现**: 从硬编码 `12,450` 改为基于 `birthDate` 实时计算
- **状态**: ✅ 已完成

---

### 4. 后端对接状态

| 功能模块 | 状态 | 备注 |
|---------|------|------|
| 登录/注册 | ✅ 已对接 | 使用 Supabase Auth |
| 用户资料获取/更新 | ✅ 已对接 | 包括昵称、简介、格言、头像、出生日期 |
| 广场动态 (Feed) | ✅ 已对接 | 支持分页加载、点赞 |
| 发布动态 | ✅ 已对接 | |
| 个人动态列表 | ✅ 已对接 | |
| 记忆碎片 (LifeContext) | ✅ 已对接 | 加载、创建、删除 |
| Connect the Dots | ✅ 已对接 | 加载洞察结果 |
| 记忆收集题库 | ✅ 已对接 | 随机获取题目，保存回答为记忆碎片 |
| 头像上传 | ✅ 已对接 | 通过 Signed URL 上传至 Storage |
| 通知系统 | ✅ 后端已部署 | 前端未接入 UI |

---

### 5. 已知问题 / TODO

- [ ] **Storage Bucket**: 头像上传需要确保 Supabase Storage 中存在 `public` bucket（或由 Edge Function 指定的 bucket）
- [ ] **通知 UI**: 后端 `get-notifications` / `mark-notification-read` 已就绪，但前端没有通知中心页面
- [ ] **关注功能**: 后端 `follow-user` 已就绪，但前端 AI Node 卡片的"连接"按钮未实际调用
- [ ] **生命存在时长卡片**: 已从个人页删除，但相关数据计算逻辑保留在 `User.lifeDays`
- [ ] **日期解析兼容性**: 所有日期字段已改为 `String` 存储，视图层使用 `ISO8601DateFormatter` 解析，需验证各种时区场景

---

### 6. 数据库表结构

详见 `Backend/supabase/migrations/01_create_tables.sql`

核心表:
- `users` - 用户资料
- `posts` - 动态
- `likes` - 点赞
- `follows` - 关注关系
- `memory_tokens` - 记忆碎片
- `questions` - 记忆收集题库 (400题)
- `notifications` - 通知

---

## 2026-05-21 端到端测试发现（编辑资料 & 发帖）

### 测试方法
代码审查 + API 响应格式比对，模拟前端调用到后端返回的完整链路。

---

### 🔴 问题 1: 编辑资料点保存"没反应"

#### 现象
点击保存后界面卡住，无 dismiss、无错误提示。

#### 根因分析
1. **无错误提示 UI** (`EditProfileView.swift:146-150`)
   - `saveProfile()` 的 `catch` 块只执行 `print("Update profile error: ...")`
   - 所有网络/解码/上传异常都被静默吞掉，用户看不到任何反馈
   - 如果请求正在执行中，`isLoading = true` 会禁用保存按钮；若请求异常后 `isLoading = false` 已重置，按钮恢复可点，但用户仍然不知道刚才失败了

2. **头像上传链路依赖 Storage Bucket** (`upload-avatar` Edge Function)
   - Edge Function 内使用 `supabaseClient.storage.from('public')`
   - 如果 Supabase Dashboard 里没有创建名为 `public` 的 Storage Bucket，或该 bucket 未开启 public access，signed URL 生成会失败
   - 前端 `uploadAvatar()` 会 throw，被 catch 捕获后静默处理

3. **请求耗时无 Loading 感知**
   - 虽然代码里有 `isLoading`，但 UI 上只在按钮上做了 `disabled`，没有显示 ProgressView 或 Loading 文案
   - 用户可能以为"点了一下没反应"

#### 验证步骤（建议用户执行）
1. Xcode → Window → Devices and Simulators → 打开 Console 看真机日志
2. 复现保存操作，观察是否有 `Update profile error` 或 `Upload avatar error` 日志输出
3. 去 Supabase Dashboard → Storage → 确认是否存在 `public` bucket

---

### 🔴 问题 2: 发帖/发动态按钮"没反应"

#### 现象
输入内容后点击发送，sheet 不关闭，动态未出现在列表中。

#### 根因分析
1. **API 响应字段缺失导致解码失败** (`create-post` Edge Function)
   - `create-post` 的查询是：`.from('posts').insert(...).select().single()`
   - `posts` 表本身**没有** `author_name` 和 `author_avatar` 字段
   - 但前端 `Post` 模型要求：
     ```swift
     var authorName: String      // 非 Optional
     var authorAvatar: String?   // Optional
     ```
   - 因此后端返回的 JSON 中缺少 `author_name`，`JSONDecoder` 会抛出 `keyNotFound` 错误
   - `FeedViewModel.createPost()` 的 catch 块只执行 `print(...)`，无 UI 提示，sheet 不 dismiss

2. **对比正常 Feed 查询**
   - `get-feed` 和 `get-user-posts` Edge Function 使用了：
     ```sql
     .select('*, author:author_id(id, nickname, avatar_url)')
     ```
   - 这会把 `users.nickname` 映射为 `author_name`，`users.avatar_url` 映射为 `author_avatar`
   - 但 `create-post` **没有**使用这种 join 查询，返回的数据结构和 `get-feed` 不一致

#### 验证步骤（建议用户执行）
1. Xcode Console 观察是否有 `Create post error: ...` 日志
2. 如果日志显示 `No value associated with key CodingKeys(stringValue: "author_name", intValue: nil)`，即可确认是此问题

---

### 🟡 问题 3: 通用交互缺陷（影响所有异步操作）

#### 现象
所有网络请求出错时，用户得不到任何反馈。

#### 根因分析
- 前端代码中大量使用了 `print(error)` 作为错误处理手段：
  - `FeedViewModel.createPost()` → `print("Create post error: ...")`
  - `EditProfileView.saveProfile()` → `print("Update profile error: ...")`
  - `LifeContextView.loadData()` → 空 catch 块
  - `ConnectTheDotsView.loadData()` → 空 catch 块
- 缺少统一的错误提示机制（如 Alert、Toast、Snackbar）

---

### 📋 修复建议（待执行）

| 优先级 | 问题 | 修复方案 |
|-------|------|---------|
| P0 | 发帖解码失败 | 修改 `create-post` Edge Function，返回时带上 author join；或把 `Post.authorName` 改为 Optional |
| P0 | 编辑资料无反馈 | 在 `EditProfileView` 和 `FeedViewModel` 中添加 `.alert` 显示错误信息 |
| P1 | 头像上传 bucket | 在 Supabase Dashboard 创建 `public` Storage Bucket 并设置 public policy |
| P1 | 通用错误处理 | 为所有 async catch 块添加 UI 反馈（至少一个 alert） |

---

*Last updated: 2026-05-21*
