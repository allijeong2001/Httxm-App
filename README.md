# 小手机（XiaoShouJi）

AI 虚拟角色陪伴 App。微信风格 UI + iMessage 气泡动效 + 多面具独立会话 + 本地优先存储 + 粤语角色。

---

## 🌐 在线体验（V5 交互原型，无需安装）

打开：**https://allijeong2001.github.io/xiaoshouji/**

这是通过 GitHub Pages 发布的 **V5 交互原型**（源码在 `docs/index.html`），永久有效、无需安卓设备、打开浏览器即可操作。包含：粤语聊天 + 一键翻译、语音通话呼吸球、微信式红包/位置、表情包、朋友圈（含角色互动规则）、多面具分支、API 多渠道管理等全部交互。

> 说明：原型是前端演示（AI 回复为预设、不发真实网络请求）；真机 App 是下面的 Flutter 源码，由 Actions 打包成 APK。

---

## 📦 下载安装（安卓）

**v1.0.0 直接下载**：https://github.com/allijeong2001/xiaoshouji/releases/download/v1.0.0/xiaoshouji-release.apk

或在仓库 **Releases** 页查看全部版本：https://github.com/allijeong2001/xiaoshouji/releases

下载后在安卓手机上打开 APK 安装即可（需允许「安装未知来源应用」）。此链接无需登录、永久有效。

---

## 一、如何打包出 APK（全自动）

仓库托管在 GitHub 后，**只需把代码 push 到 `main` 分支**，`.github/workflows/build-apk.yml` 会自动触发：

1. 检出代码
2. 安装 Flutter SDK
3. 补齐 Android 原生目录（`flutter create --platforms=android .`）
4. `flutter pub get`
5. `flutter build apk --release`
6. 上传 APK 为 Actions 产物（保留 90 天）

### 下载 APK 的两种方式

- **方式 A（每次 push）**：打开仓库的 `Actions` 页 → 进入最新一次 `Build Android APK` 运行 → 页面底部 `Artifacts` → 下载 `xiaoshouji-apk`。
  👉 注意：GitHub 要求登录才能下载自己仓库的 artifact。
- **方式 B（公开下载链接，推荐）**：打一个 tag 即可生成永久 Release：
  ```bash
  git tag v1.0.0
  git push origin v1.0.0
  ```
  之后在仓库 `Releases` 页即可看到带 APK 的版本，任何人都能直接下载安装。

### ⚠️ 关于 Token（重要）

**整个构建流程不需要任何个人 Access Token（PAT）。** 工作流使用的是 GitHub 为每个仓库自动内置的 `GITHUB_TOKEN`（在 `permissions: contents: write` 下即可发布 Release）。

因此：
- 无需在仓库 Settings → Secrets 里配置任何密钥。
- **绝不要**把任何 `ghp_` 开头的个人令牌写进仓库文件、工作流或提交信息里——公开仓库会立刻泄露。
- 若你曾在别处明文粘贴过 classic PAT，请到 GitHub → Settings → Developer settings → Personal access tokens → Tokens (classic) 将其 **Revoke**（吊销）并重新生成最小权限的新令牌。

---

## 二、本地开发

需要本机安装 Flutter SDK（3.22+）：

```bash
flutter pub get
flutter create --platforms=android .   # 首次补齐 android 目录
flutter run
```

---

## 三、功能地图

| 模块 | 位置 | 说明 |
|---|---|---|
| 面具（多角色） | 消息列表 / 其他-面具管理 | 每个面具独立人设、头像、背景、聊天记录、长期记忆，DB 全部以 `mask_id` 隔离 |
| 聊天主界面 | 点会话进入 | 微信布局 + iMessage 弹性气泡；底部十字扩展面板 |
| 语音条 | 长按/点击 | 点击播放动效，查看原始文字 |
| 语音通话 | 右上角电话 | 全屏呼吸球，底部打字走文字流式 API（纯 UI） |
| AI 控制台 | 右上角 ⋯ | 人设、背景、世界书、回复间隔、记忆摘要、翻译、主动消息、API |
| 世界书 | 我的主页 / 控制台 | 备忘录样式，关键词触发、角色过滤、Sticky/Cooldown |
| API 渠道 | 主页 / 控制台 | OpenAI 标准格式，URL 自动清洗，30s 超时，错误码友好提示，SSE 容错 |
| 个人主页 | 消息页右上角头像 | Instagram 风格，世界书 / API 快捷入口 |
| 日记 / 表情 | 其他 Tab | 我的日记、他的日记（选角色生成）、表情包（相册/链接） |
| 红包 / 转账 | 十字面板 | UI 壳子，可改封面祝福语、金额，需输入密码 |

---

## 四、API 接入说明

App 不内置任何 API Key，由用户在「API」页自行填写。要求 OpenAI 标准格式。

Base URL 支持以下任意写法，代码会自动归一化为 `https://api.xxx.com/v1/chat/completions`：

```
https://api.xxx.com
https://api.xxx.com/
https://api.xxx.com/v1
https://api.xxx.com/v1/
https://api.xxx.com/v1/chat/completions
```

归一化逻辑见 `lib/core/utils/url_utils.dart`，幂等且杜绝 `//v1`、`/v1/v1` 等重复。

网络与流式容错见 `lib/services/api_service.dart`：
- 30 秒超时（连接 / 发送 / 接收）
- 401 / 403 / 404 / 429 / 5xx 友好弹窗，防无限转圈
- SSE 分块缓冲拼接、兼容无 `data:` 前缀、缺 `[DONE]` 也能正常收尾
