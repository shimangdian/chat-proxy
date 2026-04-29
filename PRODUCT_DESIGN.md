# 产品与交互设计

## 1. 产品定位

Chat Proxy 是一个面向个人与高级用户的跨平台 AI 聊天客户端。它不是单一厂商客户端，而是一个可配置的多模型工作台：用户可以保存多个供应商、多个 API 端点与多个模型，在会话中快速切换，并以类似 ChatGPT 的自然流式聊天体验完成文本、图片理解与图片生成内容查看。

首个实现目标为 Android 端，使用 Flutter 和 Material 3；iOS 作为同一移动端产品线的第二个交付平台，需要从项目初始化阶段保留权限、导航、安全区与系统交互适配。后续通过同一套业务核心扩展到 macOS 与 Windows。

## 2. 目标用户

- 需要同时使用 OpenAI 兼容、Anthropic、Google、Ollama、本地网关或企业代理端点的用户。
- 需要在手机上快速发起多模态对话、保存历史、比较模型输出的人。
- 需要可控 API Key、安全存储、端点切换和清晰错误反馈的技术用户。

## 3. 核心场景

1. 新建会话：用户进入应用后可直接输入问题，默认使用最近一次可用模型。
2. 切换模型：用户在聊天页顶部切换供应商/模型/端点，不打断当前会话。
3. 上传图片：用户从相册或相机添加图片，随文本一起发送给支持视觉输入的模型。
4. 查看 Markdown：模型返回标题、列表、表格、代码块、链接时保持良好排版。
5. 查看图片输出：模型返回图片 URL、base64 图片或文件引用时，以消息附件形式展示，可点开预览。
6. 管理端点：用户在设置中新增、编辑、测试、启用/禁用端点。

## 4. MVP 范围 Mobile First

优先开发 Android 端以加快验证，但所有业务核心、数据结构、适配器和 UI 组件必须按 Android/iOS 双端复用设计。iOS 不作为长期暂缓项，而是 Android MVP 后的移动端补齐版本。

### 必做

- 会话列表：新建、搜索、置顶、删除、重命名。
- 聊天页：消息流、流式输出、停止生成、重新生成、复制、删除、继续追问。
- 模型选择器：当前端点、当前模型、上下文窗口提示、能力标签。
- 端点配置：名称、协议类型、Base URL、API Key、默认模型、可选请求头。
- Markdown 渲染：GFM 风格，支持代码块、表格、引用、链接、图片。
- 图片输入：相册选择、相机拍摄、发送前预览、压缩与大小限制。
- 图片输出：网络图片、base64 图片、本地缓存图片的消息展示与预览。
- 本地存储：会话、消息、端点配置、模型列表缓存。
- 安全存储：API Key 使用系统安全存储，不写入普通数据库。
- 错误反馈：网络失败、鉴权失败、模型不支持图片、端点不可达。

### 暂缓

- 多端云同步。
- 插件与工具调用 UI。
- 团队空间和账号体系。
- 语音输入输出。
- 账号体系与 App Store / Play Store 发布流程自动化。

## 5. 信息架构

### 主导航

Android 端采用 `NavigationDrawer` 加主聊天区；iOS 端在手机宽度下优先使用 `CupertinoPageRoute` 风格的返回层级或 Material 自适应导航，避免强行套用常驻抽屉：

- 会话：历史会话列表。
- 模型：端点与模型管理。
- 设置：外观、数据、隐私、调试日志。

平板、折叠屏、macOS 与 Windows 后续采用左侧常驻边栏、中央聊天区、右侧可折叠 Inspector。

### 页面结构

- `ChatHomePage`：应用主容器，负责抽屉、聊天列表和当前会话区域。
- `ConversationListPage`：会话搜索、分组和历史管理。
- `ChatPage`：消息流、输入框、附件栏、顶部模型栏。
- `EndpointSettingsPage`：端点列表、编辑表单、连接测试。
- `ModelPickerSheet`：供应商、模型、能力标签和最近使用。
- `ImagePreviewPage`：图片大图预览、保存、复制链接。

## 6. 移动端核心界面

### 6.1 会话列表

- 顶部为搜索框与新建按钮。
- 最近会话按时间倒序显示，单项包含标题、最后一条摘要、模型名、更新时间。
- Android 长按打开菜单；iOS 使用长按菜单或滑动操作：重命名、置顶、删除、导出。
- 空状态直接呈现输入入口，不做营销型欢迎页。

### 6.2 聊天页

- 顶部栏：Android 可使用返回/抽屉入口；iOS 使用返回按钮和标题层级；两端都保留模型切换与更多操作。
- 消息流：用户消息右对齐，模型消息左对齐；图片附件在文本上方或下方按消息语义展示。
- 流式输出：逐步追加文本，底部显示停止按钮。
- Markdown：代码块带复制按钮，长表格允许横向滚动但不造成页面整体横向滚动。
- 输入区：多行输入、附件按钮、发送/停止按钮、模型能力提示。

### 6.3 端点管理

- 端点列表显示名称、协议、Base URL、状态、默认模型。
- 编辑表单使用渐进披露：基础信息默认展开，高级请求头、代理和超时设置折叠。
- 连接测试结果用明确状态展示：成功、鉴权失败、网络不可达、模型列表为空。

### 6.4 iOS 适配要点

- 遵守 iOS safe area，输入区不得贴住 Home Indicator。
- 返回手势与系统导航保持一致，不拦截系统边缘手势。
- 图片来源权限文案必须解释用途：相册用于选择图片提问，相机用于拍摄并随消息发送。
- API Key 安全存储使用 Keychain 能力，行为与 Android Keystore 保持一致。
- 分享、复制、保存图片等系统能力优先使用 iOS 原生交互。

## 7. 多模型能力设计

### 协议层

第一阶段支持：

- OpenAI Compatible：`/chat/completions` 或 `/responses` 风格，根据适配器配置处理。
- Anthropic Compatible：Messages API 适配。
- Gemini Compatible：生成内容 API 适配。
- Ollama Compatible：本地模型聊天与多模态模型适配。
- Custom Proxy：允许用户配置请求路径、鉴权头和模型字段映射。

### 模型能力标签

- `text`：文本输入输出。
- `vision`：图片输入理解。
- `image_output`：可返回图片。
- `streaming`：支持流式响应。
- `tools`：预留工具调用。
- `local`：本地模型。

聊天发送前根据能力校验。例如，当前模型无 `vision` 时，含图片的消息需要给出清晰提示并允许切换模型。

## 8. 多模态消息设计

### 图片上传

- 支持相册与相机。
- 默认压缩到可配置大小，保留原图发送选项放在高级菜单。
- 图片作为消息附件存储：本地路径、缩略图、MIME、大小、宽高、上传/发送状态。

### 图片输出

- 模型返回内容解析为统一 `MessagePart`：
  - `text`
  - `markdown`
  - `image_url`
  - `image_base64`
  - `file_ref`
- 图片消息展示缩略图，点击进入预览。
- 网络图片需要缓存；失败时展示重试占位。

## 9. 状态与反馈

- 发送中：输入区锁定发送按钮，允许停止。
- 模型输出中：消息尾部显示轻量进度状态。
- 错误：错误与对应消息绑定，提供重试、切换端点、复制错误。
- 离线：顶部显示非阻塞提示，允许查看历史。
- 端点测试：按钮进入 loading，结果在表单下方就地呈现。

## 10. 可访问性与国际化

- 触控目标不小于 48dp，图标按钮必须有 `tooltip` 与语义标签。
- 支持系统字体缩放，正文最小 16sp。
- 明暗主题都满足 WCAG AA 对比度。
- 文案先使用中文，结构预留 `intl` 本地化。

## 11. 参考来源

- Flutter iOS 部署文档：https://docs.flutter.dev/deployment/ios
- Flutter 桌面平台支持文档：https://docs.flutter.dev/platform-integration/desktop
- Flutter adaptive/responsive design 文档：https://docs.flutter.dev/ui/adaptive-responsive
- image_picker 官方包：https://pub.dev/packages/image_picker
- flutter_markdown 官方包说明：https://pub.dev/packages/flutter_markdown
- go_router 官方包：https://pub.dev/packages/go_router
- drift 官方包：https://pub.dev/packages/drift
- flutter_secure_storage 官方包：https://pub.dev/packages/flutter_secure_storage
