# Chat Proxy

一个移动端优先、兼容 Android、iOS、macOS 与 Windows 的 Flutter 多模型聊天客户端。目标是提供类似 ChatGPT 的会话体验，并支持自定义 API 端点、模型切换、Markdown 展示、图片输入与模型图片输出。

## 文档索引

- [产品与交互设计](./PRODUCT_DESIGN.md)
- [设计规范](./DESIGN_SPEC.md)
- [开发计划](./DEVELOPMENT_PLAN.md)
- [开发规范](./DEVELOPMENT_SPEC.md)
- [Agent 协作说明](./Agent.md)

## 当前阶段

优先完成 Android 端 MVP，同时从架构、权限、主题和导航上预留 iOS 适配；随后交付 iOS 移动端版本，再扩展 macOS 与 Windows 桌面端。

## 开发启动

当前项目通过 `.fvmrc` 固定 Flutter 3.41.2，建议使用 FVM 命令：

```bash
fvm flutter pub get
fvm flutter run -d emulator-5554
```

已完成首版 Flutter 工程、移动端聊天工作台、端点设置雏形、Markdown 展示、图片选择入口和 iOS 权限声明。
