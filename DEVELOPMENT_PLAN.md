# 开发计划

## 1. 技术方向

- 客户端：Flutter，Android 优先实现，iOS 同级兼容，保留 macOS 与 Windows 平台目录。
- UI：Material 3，使用自定义 Theme Extension 管理聊天专用 token。
- 状态管理：Riverpod。
- 路由：go_router。
- 网络：Dio + 流式响应解析。
- 本地数据库：Drift / SQLite。
- 安全存储：flutter_secure_storage。
- 图片选择：image_picker。
- Markdown：优先评估 `flutter_markdown_plus` 或自维护 Markdown 渲染封装；`flutter_markdown` 已标记 discontinued，但其 API 和生态仍可作为兼容参考。

## 2. 分层架构

```text
lib/
  app/                  # App 启动、路由、主题、全局 Provider
  core/                 # 通用错误、Result、日志、平台能力
  features/
    chat/               # 会话、消息、聊天 UI 与控制器
    endpoints/          # 端点配置、模型列表、连接测试
    settings/           # 外观、隐私、数据管理
    media/              # 图片选择、压缩、缓存、预览
  data/
    db/                 # Drift tables/DAOs
    secure/             # API Key 安全存储
    network/            # Dio client、SSE/stream parser
  llm/
    adapters/           # 各供应商适配器
    models/             # 请求/响应 DTO、能力定义
    registry/           # Provider registry 与模型能力表
```

## 3. 数据模型

### EndpointConfig

- `id`
- `name`
- `providerType`
- `baseUrl`
- `authType`
- `apiKeyRef`
- `defaultModel`
- `headersJson`
- `timeoutSeconds`
- `isEnabled`
- `createdAt`
- `updatedAt`

### ModelInfo

- `id`
- `endpointId`
- `name`
- `displayName`
- `capabilities`
- `contextWindow`
- `isDefault`
- `lastUsedAt`

### Conversation

- `id`
- `title`
- `pinned`
- `archived`
- `lastModel`
- `createdAt`
- `updatedAt`

### Message

- `id`
- `conversationId`
- `role`
- `status`
- `model`
- `endpointId`
- `contentText`
- `rawResponsePath`
- `createdAt`

### MessagePart

- `id`
- `messageId`
- `type`
- `text`
- `uri`
- `mimeType`
- `width`
- `height`
- `sizeBytes`
- `metadataJson`
- `sortOrder`

## 4. 里程碑

### M0：项目初始化

- 创建 Flutter 项目并启用 Android、iOS、macOS、Windows。
- 配置 lint、格式化、测试、构建脚本。
- 建立主题、路由、基础目录结构。
- 配置 Android 和 iOS 的网络、相册、相机、安全存储权限占位。

交付：可运行空壳应用，含主导航与主题切换。

### M1：Android 聊天 MVP

- 会话列表与聊天页。
- 本地会话和消息存储。
- OpenAI Compatible 文本聊天适配。
- 流式输出、停止生成、重新生成。
- Markdown 消息渲染。

交付：可配置一个 OpenAI 兼容端点并完成文本对话。

### M1.5：iOS 移动端适配

- 启用 iOS 工程配置、Bundle ID、权限描述和 Keychain 能力。
- 校验 safe area、软键盘、返回手势、底部 Sheet 和图片选择流程。
- 适配相册/相机权限文案与 iOS 图片选择异常处理。
- 验证 secure storage 在 iOS Keychain 下的读写、删除和升级兼容。
- 完成 iOS 真机或模拟器基础回归。

交付：iOS 端可完成与 Android MVP 等价的文本聊天、端点配置和 Markdown 展示。

### M2：端点与模型管理

- 端点 CRUD。
- API Key 安全存储。
- 模型列表拉取/缓存/手动录入。
- 连接测试与错误解释。
- 聊天页快速切换端点和模型。

交付：可管理多个端点并在会话中切换。

### M3：图片输入与图片输出

- 相册/相机图片选择。
- 发送前预览、删除、大小限制。
- Vision 请求适配。
- 模型返回图片 URL/base64 的统一展示。
- 图片缓存与预览页。

交付：支持图片上传和图片响应展示。

### M4：供应商扩展

- Anthropic adapter。
- Gemini adapter。
- Ollama adapter。
- Custom Proxy adapter。
- 模型能力校验与提示。

交付：多供应商可用，能力差异清晰。

### M5：桌面适配

- macOS/Windows 窗口布局。
- 常驻会话边栏。
- 键盘快捷键。
- 文件拖放上传图片。
- 右键菜单与可选日志面板。

交付：桌面端基本可用。

## 5. 移动端 MVP 任务拆分

1. 创建 Flutter 工程，配置 Android package name、iOS Bundle ID、Material 3、Riverpod。
2. 实现 AppTheme 与基础组件：AppScaffold、IconButton、StatusBanner、EmptyState。
3. 实现 Drift 数据库与 DAO：Conversation、Message、MessagePart、EndpointConfig。
4. 实现 secure storage API Key 引用读写。
5. 实现 EndpointSettingsPage 和连接测试。
6. 实现 LLM adapter 抽象与 OpenAI Compatible adapter。
7. 实现 ChatController：发送、流式追加、停止、重试。
8. 实现 ChatPage 与 ConversationList。
9. 实现 MarkdownMessage 组件。
10. 实现 ImageAttachmentPicker 与 ImagePreview。
11. 增加单元测试、widget 测试、Android 手测清单和 iOS 手测清单。

## 6. 风险与处理

- Markdown 包状态变化：将 Markdown 渲染封装在 `MarkdownMessage` 内，避免全局耦合。
- 不同模型多模态协议差异大：统一内部 `MessagePart`，适配器只负责协议转换。
- API Key 泄漏风险：Key 只存 secure storage，日志和导出必须脱敏。
- 流式响应格式不一致：每个 adapter 单独 parser，公共层只消费统一事件。
- Android 后台恢复丢图片：启动时调用 image picker lost data 恢复流程。
- iOS 权限与相册行为差异：权限描述写入 `Info.plist`，图片选择流程需要覆盖拒绝、受限访问和重新授权。
- 桌面图片上传体验不同：后续补充 file picker 和拖放，不阻塞移动端 MVP。

## 7. 测试策略

- Unit：adapter 请求构造、响应解析、能力校验、数据库 DAO。
- Widget：会话列表、聊天页、端点表单、Markdown 消息、图片预览。
- Integration：Android/iOS 端点配置到完成一次聊天。
- Golden：关键聊天状态的明暗主题截图。
- Manual：弱网、鉴权失败、停止生成、软键盘遮挡、图片过大。

## 8. 参考来源

- Riverpod 官方包：https://pub.dev/packages/flutter_riverpod
- go_router 官方包：https://pub.dev/packages/go_router
- Dio 官方包：https://pub.dev/packages/dio
- Drift 官方包：https://pub.dev/packages/drift
- image_picker 官方包：https://pub.dev/packages/image_picker
- flutter_secure_storage 官方包：https://pub.dev/packages/flutter_secure_storage
- flutter_markdown 官方包说明：https://pub.dev/packages/flutter_markdown
