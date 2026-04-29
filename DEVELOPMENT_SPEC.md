# 开发规范

## 1. 基本约定

- 语言：Dart 3+。
- 框架：Flutter Stable。
- UI：Material 3。
- 平台优先级：Android > iOS > macOS > Windows。
- 代码风格：遵循 `flutter_lints`，提交前运行 `dart format` 和 `flutter analyze`。

## 2. 目录规范

```text
lib/
  app/
  core/
  data/
  features/
  llm/
test/
  unit/
  widget/
  integration/
```

规则：

- `features/*/presentation` 只放 UI 与 ViewModel/Controller。
- `features/*/domain` 放实体、用例、仓储接口。
- `features/*/data` 放仓储实现或 feature 私有数据转换。
- 跨供应商模型协议放 `llm/`，不要散落在聊天 UI 中。
- 平台差异代码集中放 `core/platform` 或对应 adapter。

## 3. 命名规范

- 文件名：`snake_case.dart`。
- 类名：`PascalCase`。
- Provider：以 `Provider`、`Notifier` 或 `Controller` 结尾。
- 页面：`*Page`。
- 弹层：`*Sheet` 或 `*Dialog`。
- 组件：按业务语义命名，如 `MessageBubble`、`ModelPickerSheet`。

## 4. 状态管理

- 使用 Riverpod。
- 简单派生状态使用 `Provider`。
- 异步加载使用 `AsyncNotifier` 或 `FutureProvider`。
- 聊天发送和流式输出使用明确的 controller，状态包含：
  - `messages`
  - `activeEndpoint`
  - `activeModel`
  - `isStreaming`
  - `composerAttachments`
  - `lastError`

## 5. 网络规范

- 所有请求通过 `LlmAdapter` 抽象发起。
- UI 不直接依赖 Dio。
- adapter 输出统一事件：

```dart
sealed class LlmStreamEvent {
  const LlmStreamEvent();
}

class LlmTextDelta extends LlmStreamEvent {
  const LlmTextDelta(this.text);
  final String text;
}

class LlmImagePart extends LlmStreamEvent {
  const LlmImagePart(this.uri, {this.mimeType});
  final Uri uri;
  final String? mimeType;
}

class LlmCompleted extends LlmStreamEvent {
  const LlmCompleted();
}
```

- 超时、取消、鉴权失败、速率限制要映射为领域错误，不把原始异常直接展示给用户。
- 日志中不得打印 API Key、Authorization、Cookie、图片 base64 全量内容。

## 6. 端点与模型适配规范

所有供应商适配器实现：

```dart
abstract interface class LlmAdapter {
  String get providerType;
  Future<List<ModelInfo>> listModels(EndpointConfig endpoint);
  Stream<LlmStreamEvent> sendMessage(LlmRequest request);
  Future<EndpointTestResult> testEndpoint(EndpointConfig endpoint);
}
```

适配器职责：

- 将内部 `LlmRequest` 转换为供应商请求。
- 解析流式和非流式响应。
- 提取 text、image、tool call 等消息片段。
- 将错误映射为统一错误类型。

禁止：

- 在 UI 层拼接供应商请求 JSON。
- 在 adapter 内直接写数据库。
- 在 adapter 内读取未脱敏 UI 文案。

## 7. 数据与安全

- API Key 只存 `flutter_secure_storage`，数据库保存 `apiKeyRef`。
- Android 使用 Keystore，iOS 使用 Keychain；两端都必须支持新增、读取、更新、删除和迁移。
- 导出会话时默认不导出端点密钥。
- 删除端点时，必须同步删除 secure storage 中的 key。
- 数据库 migration 必须可重复执行并有测试。
- 图片缓存按会话或消息关联，删除会话时清理孤立附件。

## 8. UI 开发规范

- 所有页面使用主题 token，不在组件中散落 raw hex。
- 图标按钮必须有 tooltip。
- 触控目标不小于 48dp。
- iOS 页面必须显式处理 safe area、软键盘避让和系统返回手势。
- 输入框必须有 label 或明确语义。
- 不做只有 hover 才可发现的关键操作。
- 长列表使用懒加载或虚拟化思路，避免一次性渲染过多消息。
- 聊天消息组件必须处理：
  - loading
  - streaming
  - failed
  - completed
  - copied
  - image loading failed

## 9. Markdown 与图片规范

- Markdown 渲染封装在 `MarkdownMessage`，外部不直接引用具体第三方包。
- 代码块复制逻辑由 `CodeBlockView` 负责。
- 图片统一经过 `MessageImage` 展示，支持：
  - network URL
  - local file
  - base64 decoded cache file
  - asset/resource fallback
- 图片尺寸需要预留 aspect ratio，避免消息流跳动。
- 大图预览使用独立页面或 Dialog，支持缩放和保存。

## 10. 错误处理规范

错误分层：

- `NetworkFailure`
- `AuthFailure`
- `RateLimitFailure`
- `ModelCapabilityFailure`
- `InvalidEndpointFailure`
- `ParseFailure`
- `StorageFailure`
- `UnknownFailure`

用户文案原则：

- 说明发生了什么。
- 给出可操作建议。
- 保留复制调试信息入口。

示例：

```text
当前模型不支持图片输入。请切换到带 vision 标签的模型后重试。
```

## 11. 测试规范

- 新增 adapter 必须有请求构造与响应解析测试。
- 新增数据库表必须有 migration 测试。
- 新增页面至少有一个基础 widget test。
- 修复 bug 时优先补回归测试。
- 提交前至少运行：

```bash
dart format .
flutter analyze
flutter test
```

## 12. Git 与提交规范

提交信息建议：

- `feat: add endpoint settings page`
- `fix: handle stream cancellation`
- `docs: add design spec`
- `test: cover openai response parser`

每次提交尽量聚焦一个功能或修复。不要把格式化、重构和功能大改混在一起。

## 13. 发布检查

移动端 MVP 发布前必须检查：

- Debug 日志无密钥。
- API Key 删除流程可用。
- 鉴权失败、网络失败、模型不支持图片均可理解。
- Markdown 表格与代码块不会撑破布局。
- 图片上传权限、相机权限、相册权限流程正常。
- iOS `Info.plist` 权限文案完整，相册受限访问和拒绝授权状态可恢复。
- Android Keystore 与 iOS Keychain 中的 API Key 不会进入普通备份或导出。
- 深色模式可读。
- App 在断网启动时可查看历史。
