# 云己 CloudSelf

一个基于 SwiftUI 开发的类微博社交应用 v1 版本。

## 项目结构

```
CloudSelf/
├── CloudSelfApp.swift          # App 入口
├── ContentView.swift           # 根视图（登录态判断）
├── MainTabView.swift           # 底部 Tab 导航
├── Models/
│   ├── User.swift              # 用户模型
│   └── Post.swift              # 动态模型
├── ViewModels/
│   ├── AuthViewModel.swift     # 认证逻辑
│   ├── FeedViewModel.swift     # 广场逻辑
│   └── ProfileViewModel.swift  # 个人主页逻辑
└── Views/
    ├── Auth/
    │   ├── LoginView.swift     # 登录页
    │   └── RegisterView.swift  # 注册页
    ├── Feed/
    │   ├── FeedView.swift      # 广场页
    │   ├── PostRowView.swift   # 动态卡片
    │   └── NewPostView.swift   # 发布动态
    └── Profile/
        ├── ProfileView.swift       # 个人主页
        ├── ProfileHeaderView.swift # 头部信息
        ├── ProfileStatsView.swift  # 数据统计
        ├── ProfileActionsView.swift # 操作按钮
        ├── ProfilePostsView.swift  # 个人动态列表
        ├── EditProfileView.swift   # 编辑资料
        └── SettingsView.swift      # 设置页
```

## 已实现功能

### 登录注册
- 用户名/密码登录（当前为模拟，可自行接入后端）
- 昵称、用户名、密码注册
- 表单校验（非空、密码一致性）
- 加载状态与错误提示

### 广场（Feed）
- 动态列表展示（模拟数据）
- 点赞/取消点赞
- 评论数、转发数展示
- 发布新动态（文字）
- 下拉刷新
- 时间格式化（刚刚、N分钟前等）

### 个人主页
- 头像、昵称、用户名、简介展示
- 动态数 / 粉丝数 / 关注数统计
- 编辑资料（页面框架）
- 个人动态列表
- 设置页面（框架）
- 退出登录

## 运行方式

1. 使用 Xcode 15+ 打开 `CloudSelf.xcodeproj`
2. 选择 iPhone 模拟器或真机
3. 点击运行（⌘+R）

## 下一步建议

- 接入后端 API（登录、注册、获取动态、发布动态等）
- 添加图片上传与展示功能
- 实现评论和转发功能
- 添加关注/取关功能
- 接入推送通知
