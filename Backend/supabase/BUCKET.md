# 云己 Supabase Storage Bucket 配置指引

云己 App 目前需要以下 Storage Bucket 来支持图片/媒体上传功能。

## 前置条件

1. 登录 [Supabase Dashboard](https://supabase.com/dashboard)
2. 进入你的项目 `uklmfxwzdipzkkkorzga`

---

## 需要创建的 Bucket

| Bucket 名称 | 用途 | 公开访问 |
|---|---|---|
| `avatars` | 用户头像上传 | 是 |
| `posts` | 动态/PO文配图上传 | 是 |
| `memory_media` | 意识Token的记忆碎片媒体（照片/语音） | 是 |

---

## 创建步骤（Dashboard 图形界面）

### 1. 创建 Bucket

1. 左侧菜单 → **Storage**
2. 点击 **New bucket**
3. 按上表逐个创建三个 bucket
4. 每个 bucket 的 **Public bucket** 开关要打开（前端可以直接通过 URL 访问图片）

### 2. 配置 RLS 策略

对每个 bucket，点击 bucket 名称进入后，选择 **Policies** 标签页，添加以下策略：

#### avatars

| 名称 | 类型 | 定义 |
|---|---|---|
| Avatar public read | `SELECT` | `true`（所有人可读） |
| Avatar upload own | `INSERT` | `auth.uid() = (storage.foldername(name))[1]::uuid` |
| Avatar delete own | `DELETE` | `auth.uid() = (storage.foldername(name))[1]::uuid` |

#### posts

| 名称 | 类型 | 定义 |
|---|---|---|
| Post media public read | `SELECT` | `true`（所有人可读） |
| Post media upload own | `INSERT` | `auth.uid() = (storage.foldername(name))[1]::uuid` |
| Post media delete own | `DELETE` | `auth.uid() = (storage.foldername(name))[1]::uuid` |

#### memory_media

| 名称 | 类型 | 定义 |
|---|---|---|
| Memory media read own | `SELECT` | `auth.uid() = (storage.foldername(name))[1]::uuid` |
| Memory media upload own | `INSERT` | `auth.uid() = (storage.foldername(name))[1]::uuid` |
| Memory media delete own | `DELETE` | `auth.uid() = (storage.foldername(name))[1]::uuid` |

**文件夹命名约定**：上传时文件路径建议按 `user_id/filename.jpg` 格式组织，这样 `(storage.foldername(name))[1]` 就能提取出 user_id 用于 RLS 校验。

---

## 一键 SQL 脚本（推荐）

如果你更熟悉 SQL Editor，可以直接在 Dashboard → **SQL Editor** → **New query** 中执行以下脚本：

```sql
-- ============================================
-- 创建 Storage Buckets
-- ============================================

insert into storage.buckets (id, name, public) values
  ('avatars', 'avatars', true),
  ('posts', 'posts', true),
  ('memory_media', 'memory_media', true)
on conflict (id) do update set public = true;

-- ============================================
-- avatars bucket RLS policies
-- ============================================

create policy "Avatar public read"
  on storage.objects for select
  using ( bucket_id = 'avatars' );

create policy "Avatar upload own"
  on storage.objects for insert
  with check (
    bucket_id = 'avatars'
    and auth.uid() = (storage.foldername(name))[1]::uuid
  );

create policy "Avatar delete own"
  on storage.objects for delete
  using (
    bucket_id = 'avatars'
    and auth.uid() = (storage.foldername(name))[1]::uuid
  );

-- ============================================
-- posts bucket RLS policies
-- ============================================

create policy "Post media public read"
  on storage.objects for select
  using ( bucket_id = 'posts' );

create policy "Post media upload own"
  on storage.objects for insert
  with check (
    bucket_id = 'posts'
    and auth.uid() = (storage.foldername(name))[1]::uuid
  );

create policy "Post media delete own"
  on storage.objects for delete
  using (
    bucket_id = 'posts'
    and auth.uid() = (storage.foldername(name))[1]::uuid
  );

-- ============================================
-- memory_media bucket RLS policies
-- ============================================

create policy "Memory media read own"
  on storage.objects for select
  using (
    bucket_id = 'memory_media'
    and auth.uid() = (storage.foldername(name))[1]::uuid
  );

create policy "Memory media upload own"
  on storage.objects for insert
  with check (
    bucket_id = 'memory_media'
    and auth.uid() = (storage.foldername(name))[1]::uuid
  );

create policy "Memory media delete own"
  on storage.objects for delete
  using (
    bucket_id = 'memory_media'
    and auth.uid() = (storage.foldername(name))[1]::uuid
  );
```

执行完成后，前端的上传功能即可正常工作。
