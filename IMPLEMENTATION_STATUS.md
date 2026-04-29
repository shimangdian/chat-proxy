# Implementation Status

## 已完成

- 初始化 Flutter 工程，启用 Android、iOS、macOS、Windows。
- 接入 Riverpod、go_router、Dio、Drift、secure storage、image_picker、flutter_markdown_plus 等基础依赖。
- 建立应用入口、独立路由实例、Material 3 明暗主题。
- 实现移动端优先聊天工作台：
  - 会话列表与新建会话。
  - 当前端点/模型选择。
  - 消息流、本地模拟流式回复和 OpenAI Compatible 真实流式发送。
  - Markdown 渲染。
  - 图片附件选择、预览、删除入口。
- 实现端点设置雏形：
  - 默认 OpenAI Compatible 与 Ollama 示例端点。
  - 新增端点表单。
  - API Key 隐藏/显示输入流程。
- 建立 LLM adapter、request、stream event 的接口骨架。
- 实现 OpenAI Compatible adapter：
  - `/chat/completions` 流式请求。
  - SSE `data:` 增量解析。
  - 文本消息和图片消息转换。
  - 联网搜索配置透传。
  - reasoning effort 配置透传。
  - `reasoning_content` / `reasoning` / `thinking` 可见思考内容展示。
  - `/models` 连接测试。
  - 鉴权、超时、404、429 等错误友好提示。
- API Key 已接入 `flutter_secure_storage`，端点配置只保留 key 引用。
- 本地模拟端点改为分块流式输出，开发预览响应更快。
- 补充 Android 相机/图片权限与 iOS 相册/相机权限说明。

## 已验证

```bash
/Users/heiwawa/fvm/versions/3.41.2/bin/flutter analyze
/Users/heiwawa/fvm/versions/3.41.2/bin/flutter test
/Users/heiwawa/fvm/versions/3.41.2/bin/flutter build ios --simulator
```

结果：

- `flutter analyze`：通过。
- `flutter test`：2 个 widget 测试通过。
- `flutter build ios --simulator`：通过，生成 `build/ios/iphonesimulator/Runner.app`。
- `fvm flutter run -d emulator-5554`：通过，已安装并运行到 Android 模拟器。
- `fvm flutter build apk --debug`：通过，生成 `build/app/outputs/flutter-apk/app-debug.apk`。
- `fvm flutter run -d 16893A06-B261-4E7C-9A9A-E21E41973029`：通过，已同步到 iPhone 16 Pro 模拟器。

## Android 环境处理

Android 首次运行前遇到过本机环境问题，已处理：

- 使用 Android Studio 自带 JBR：`/Applications/Android Studio.app/Contents/jbr/Contents/Home`。
- 删除并重新安装损坏的 NDK `28.2.13676358`。
- 安装 Android SDK Platform 36、BuildTools 28.0.3、CMake 3.22.1。
- 接受 Android SDK licenses。

详见 `.learnings/ERRORS.md`。

## 下一步

1. 将端点配置从内存状态迁移到本地数据库。
2. 给真实端点增加编辑、删除、更新 API Key。
3. 增加停止生成的网络取消能力。
4. 扩展 Anthropic、Gemini、Ollama adapter。
5. 重新评估 Drift/SQLite 依赖接入方式，避免构建时从 GitHub 拉取 native asset 阻塞 Android 构建。
