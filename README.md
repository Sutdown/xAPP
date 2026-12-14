# xAPP

个人应用实验仓库。

## 状态

已有应用：

- `apps/memo_flutter` — Trace：小王子绘本风的个人记录 App（Flutter，Android + Web）

## 目录规划

```
xAPP/
├─ apps/        # 各个独立的应用或实验
├─ packages/    # 可复用的组件、工具函数
└─ docs/        # 设计记录与决策笔记
```

按需创建，不预先铺空目录。

## 约定

- 一次提交只做一件事，提交信息用祈使句说明改了什么。
- 不提交 `node_modules`、构建产物、本地环境变量。
- 二进制资源、体积较大的素材走单独的存储，不塞进 git 历史。

## 开发

### Trace · `apps/memo_flutter`

本地命令：

```powershell
# 预览 Web（产物在 build/web，可用 tools/preview_server.py 起本地服务）
flutter build web --release

# 本地打签名的 Android APK（需要先设置 DEEPSEEK_API_KEY 环境变量，签名读本地 android/key.properties）
.\build.ps1
```

## 发布 Android

GitHub Actions 监听 `memo-v*` 标签，自动构建签名 APK 并创建 GitHub Release：

1. 把 `apps/memo_flutter/pubspec.yaml` 的 `version: x.y.z+N` 里的 `N` 加一（版本号只有一个来源，tag 必须和它一致）
2. 提交并推送 `main`
3. 打标签并推送：`git tag memo-v-x.y.z+N && git push origin memo-v-x.y.z+N`
4. Actions 校验 tag、跑 `flutter analyze` / `flutter test`、构建 APK、发布 Release
5. 手机端：首次从 Release 装一次；之后「我的信息 → 检查更新」或启动自动检测都会提示新版本，
   应用内下载并调起系统安装页。同签名覆盖安装，本机记录和设置保留。

仓库 Secrets（Settings → Secrets and variables → Actions）：

| Secret | 用途 |
| --- | --- |
| `MEMO_KEYSTORE_BASE64` | 签名 keystore 的 base64（必须和手机上已装版本是同一个 key，否则只能卸载重装，会丢本机数据） |
| `MEMO_KEY_ALIAS` | keystore alias |
| `MEMO_KEY_PASSWORD` | key 密码 |
| `MEMO_STORE_PASSWORD` | keystore 密码 |
| `DEEPSEEK_API_KEY` | 构建时通过 `--dart-define` 注入，不写进仓库 |
