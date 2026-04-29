# Agent.md

## 项目目标

构建一个 Flutter 跨平台 AI 聊天客户端，先交付 Android 端 MVP，随后补齐 iOS 移动端版本，后续兼容 macOS 与 Windows。产品类似 ChatGPT，但核心差异是支持多供应商、多 API 端点、模型切换、Markdown 展示、图片上传和模型图片输出。

## 当前阶段

当前仓库处于设计与计划阶段。实现前请先阅读：

- `PRODUCT_DESIGN.md`
- `DESIGN_SPEC.md`
- `DEVELOPMENT_PLAN.md`
- `DEVELOPMENT_SPEC.md`

## 技术约束

- 使用 Flutter。
- Android 优先实现，iOS 同级兼容，保留 macOS 和 Windows 适配空间。
- UI 使用 Material 3，并遵循 `DESIGN_SPEC.md`。
- 状态管理优先 Riverpod。
- 路由优先 go_router。
- 本地数据库优先 Drift / SQLite。
- API Key 必须使用 secure storage，不得写入普通数据库、日志或导出文件。

## 开发原则

- 先做真实可用的聊天工作台，不做静态壳和营销页。
- 业务能力先抽象，再接 UI：端点、模型、消息、多模态内容要有清晰边界。
- 多模型请求必须经过 adapter 层，UI 不直接拼供应商请求。
- Markdown 和图片渲染必须封装，避免第三方包泄漏到业务各处。
- 所有用户可见错误都要有操作建议。
- 保持移动端小屏优先，任何新增 UI 都要同时考虑 Android/iOS 软键盘、安全区、系统返回手势和触控尺寸。

## 推荐实现顺序

1. 初始化 Flutter 项目和目录结构。
2. 建立主题、路由和基础导航。
3. 建立 Drift 数据库和 secure storage。
4. 实现端点配置和连接测试。
5. 实现 OpenAI Compatible 文本聊天。
6. 实现聊天页、会话列表和 Markdown 展示。
7. 实现图片上传与图片输出展示。
8. 扩展 Anthropic、Gemini、Ollama 和 Custom Proxy。
9. 做 iOS 真机/模拟器适配和权限校验。
10. 做 macOS/Windows 响应式布局与键鼠体验。

## 代码质量要求

提交前运行：

```bash
dart format .
flutter analyze
flutter test
```

如果 Flutter 工程尚未初始化，请先完成项目创建，再运行对应命令。

## 禁止事项

- 不要把 API Key 写入数据库明文字段。
- 不要在日志中打印 Authorization、Cookie 或完整 base64 图片。
- 不要在 UI 组件里直接写供应商 API JSON。
- 不要为了短期演示牺牲 adapter 抽象。
- 不要引入与移动端 MVP 无关的大型依赖。
- 不要改动与当前任务无关的用户文件。

## 协作说明

当 Agent 接手任务时，先确认当前目标属于哪个里程碑。若任务涉及 UI，请同时检查 `DESIGN_SPEC.md` 的触控、色彩、排版和响应式规则。若任务涉及模型调用，请优先检查 `DEVELOPMENT_SPEC.md` 的 adapter、错误处理和安全规范。
