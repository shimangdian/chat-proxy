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

## 环境要求

当前项目通过 `.fvmrc` 固定 Flutter `3.41.2`，建议统一使用 FVM。

```bash
fvm install
fvm use
```

如果你本地已经装好了对应版本，也可以直接执行 `fvm flutter ...`，无需手动切换全局 Flutter。

## 本地开发命令

首次拉起项目：

```bash
fvm flutter pub get
```

查看可用设备：

```bash
fvm flutter devices
```

启动开发环境：

```bash
fvm flutter run -d emulator-5554
```

也可以按平台替换设备 ID，例如：

```bash
fvm flutter run -d android
fvm flutter run -d ios
fvm flutter run -d macos
fvm flutter run -d windows
```

常用辅助命令：

```bash
fvm flutter analyze
fvm flutter test
fvm flutter clean
```

## 打包命令

Android Debug APK：

```bash
fvm flutter build apk --debug
```

Android Release APK：

```bash
fvm flutter build apk --release
```

Android App Bundle：

```bash
fvm flutter build appbundle --release
```

iOS 模拟器包：

```bash
fvm flutter build ios --simulator
```

iOS 真机 / 发布构建：

```bash
fvm flutter build ios --release
```

macOS 桌面包：

```bash
fvm flutter build macos
```

Windows 桌面包：

```bash
fvm flutter build windows
```

## 备注

- Android 首次运行前请先启动模拟器，或连接真机并开启调试。
- iOS 构建依赖 Xcode 与 CocoaPods；如遇 Pod 依赖问题，可在项目根目录执行 `cd ios && pod install`。
- Windows 与 macOS 桌面构建分别需要对应平台的本机环境。

已完成首版 Flutter 工程、移动端聊天工作台、端点设置雏形、Markdown 展示、图片选择入口和 iOS 权限声明。
