# 设计规范

## 1. 设计原则

- 工具优先：首屏就是可用聊天工作台，不做营销页。
- 移动优先：先保证 Android 与 iOS 单手可用、输入舒适、状态明确，再扩展桌面。
- 专业克制：面向高频工作，界面安静、信息密度适中，不使用大面积装饰渐变。
- 平台自适应：Android 使用 Material 3 习惯；iOS 尊重安全区、返回手势和系统弹层节奏；macOS/Windows 后续增强键鼠、窗口和快捷键体验。
- 多模态清晰：文本、Markdown、图片、错误、附件状态都应有稳定布局，避免消息跳动。

## 2. 视觉风格

采用 Material 3 + 轻量工作台风格。

- 圆角：小组件 8dp，输入框 16dp，底部 Sheet 顶角 24dp。
- 阴影：仅用于浮层、菜单、预览层；消息气泡主要靠色面和边框区分。
- 分割：用低对比边线和留白组织信息。
- 图标：使用 Material Symbols 或 Flutter 内置 Material Icons，同一页面保持 24dp 线性风格。

## 3. 色彩 Token

### Light

- `primary`: `#2459D6`
- `onPrimary`: `#FFFFFF`
- `primaryContainer`: `#DCE5FF`
- `onPrimaryContainer`: `#102A66`
- `secondary`: `#4B5563`
- `background`: `#F7F8FA`
- `surface`: `#FFFFFF`
- `surfaceVariant`: `#EEF1F5`
- `outline`: `#D0D5DD`
- `onSurface`: `#111827`
- `onSurfaceVariant`: `#4B5563`
- `error`: `#B42318`
- `success`: `#067647`
- `warning`: `#B54708`

### Dark

- `primary`: `#8EAAFF`
- `onPrimary`: `#08245F`
- `primaryContainer`: `#173B8F`
- `onPrimaryContainer`: `#E6ECFF`
- `secondary`: `#AEB6C2`
- `background`: `#101318`
- `surface`: `#171B22`
- `surfaceVariant`: `#222832`
- `outline`: `#394150`
- `onSurface`: `#F4F6F8`
- `onSurfaceVariant`: `#C4CBD5`
- `error`: `#FDA29B`
- `success`: `#75E0A7`
- `warning`: `#FEC84B`

## 4. 字体与排版

Flutter 使用系统字体栈：

- Android：Roboto / Noto Sans CJK。
- iOS：SF Pro / PingFang SC。
- macOS：SF Pro / PingFang SC。
- Windows：Segoe UI / Microsoft YaHei。

类型层级：

- `titleLarge`: 22sp / 28, weight 600，用于页面标题。
- `titleMedium`: 16sp / 24, weight 600，用于列表项标题、Sheet 标题。
- `bodyLarge`: 16sp / 24, weight 400，用于消息正文。
- `bodyMedium`: 14sp / 22, weight 400，用于辅助说明。
- `labelLarge`: 14sp / 20, weight 600，用于按钮。
- `labelSmall`: 12sp / 16, weight 500，用于能力标签、时间、状态。

正文不使用负字距；代码块使用等宽字体，字号 14sp 起。

## 5. 间距与布局

- 基础间距单位：4dp。
- 常用间距：4 / 8 / 12 / 16 / 20 / 24 / 32。
- 屏幕边距：Android/iOS 手机 16dp；折叠屏和平板 24dp；桌面 32dp。
- 消息间距：同角色连续消息 6dp，不同角色 14dp。
- 输入区安全区：始终包含底部 safe area padding。

## 6. 组件规范

### 顶部模型栏

- 高度 56dp。
- 展示当前模型名与端点名，模型能力用短标签展示。
- 点击打开 `ModelPickerSheet`。
- 网络/鉴权错误时在模型名旁显示状态图标，并提供详情入口。

### 会话列表项

- 高度建议 72dp。
- 标题最多两行，摘要一行省略。
- 右侧显示更新时间或失败状态。
- 置顶会话显示 pin 图标，不单靠颜色区分。

### 消息气泡

- 最大宽度：手机 86%，平板/桌面 720dp。
- 用户消息：使用 `primaryContainer`。
- 模型消息：使用 `surface`，带 1dp outline。
- 错误消息：使用 error container 风格，并带重试按钮。
- 消息操作栏：复制、重新生成、删除、查看原始响应，默认在消息获得焦点或长按后显示。

### Markdown 内容

- 标题保持层级，但在气泡内限制字号，避免过大。
- 代码块独立容器，顶部显示语言与复制按钮。
- 表格放入局部横向滚动区域。
- 链接使用 primary 色并有下划线或明确点击状态。
- 图片 Markdown 使用统一图片消息组件渲染。

### 输入区

- 高度随文本增长，最多 6 行，超过后内部滚动。
- 左侧附件按钮，右侧发送/停止按钮。
- 附件预览以缩略图行显示，可删除。
- 当前模型不支持图片时，附件按钮仍可点击，但选择后要引导切换模型。

### 表单

- 所有输入都有可见 label，不使用仅 placeholder 的表单。
- 必填项标注。
- 错误信息显示在字段下方。
- API Key 默认隐藏，提供显示/隐藏按钮。

## 7. 响应式规则

### Android 手机

- 单列布局。
- 会话列表通过抽屉或独立页进入。
- 模型选择与端点编辑使用底部 Sheet 或全屏 Dialog。

### iOS 手机

- 单列布局。
- 会话列表优先通过返回层级进入，必要时使用自适应侧边入口。
- 模型选择与端点编辑使用底部 Sheet、全屏表单或平台一致的 modal。
- 输入区必须避开 Home Indicator，并随软键盘平滑上移。
- 保留系统返回手势，不在聊天内容区绑定冲突的横向滑动。

### 平板、折叠屏

- 宽度 >= 840dp 时采用双栏：左侧会话列表，右侧聊天页。
- 输入区固定在聊天页底部。

### macOS/Windows

- 左侧常驻边栏 280dp。
- 中央聊天区最大内容宽度 900dp。
- 设置页使用双栏：左侧设置分类，右侧表单。
- 支持鼠标悬停状态、右键菜单和快捷键。

## 8. 动效

- 页面切换：200-300ms，遵循平台默认方向。
- Sheet：250ms，ease-out 进入，ease-in 退出。
- 消息出现：轻微 fade + translateY，不超过 180ms。
- 流式输出不做逐字复杂动画，以稳定阅读为主。
- 遵守系统 reduce motion 设置。

## 9. 可访问性

- 触控目标至少 48dp，间距至少 8dp。
- 所有图标按钮提供 `tooltip` 和 `semanticLabel`。
- 色彩语义必须配合文本或图标。
- 支持 TalkBack 与 VoiceOver 读取消息角色、时间、状态和附件类型。
- 键盘 Tab 顺序与视觉顺序一致，为桌面端预留。

## 10. 设计验收清单

- Android 与 iOS 小屏无横向溢出。
- 输入区在软键盘弹出时不遮挡消息。
- Markdown 代码块和表格可读、可复制、不撑破布局。
- 图片上传失败、发送中、发送成功、预览加载失败均有状态。
- 明暗主题对比度达标。
- 端点配置错误能被用户理解并修复。
