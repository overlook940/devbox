# 轻码 DevBox

一款面向 macOS 开发者的轻量级原生菜单栏工具箱，采用 **Swift + SwiftUI + AppKit** 混合原生架构（零 WebView），聚合日常高频开发工具，支持全局快捷键在任意桌面和全屏应用上方毫秒级呼出。

---

## 核心特性

- **原生轻量体验**：纯 Swift 原生渲染，Release 打包后 `.app` 体积约 **3.5 MB**，自动适配 macOS 浅色 / 深色模式。
- **菜单栏常驻与全屏悬浮**：隐藏 Dock 图标（`LSUIElement = YES`），基于自定义 `NSPanel` 实现全屏应用上方不切屏浮出；支持拖动、原生红绿灯控制、置顶切换及按 `Esc` 一键隐藏。
- **全局热键呼出**：基于 `KeyboardShortcuts`（默认 `⌥ Space`），无需申请系统辅助功能权限即可全局呼出，支持在偏好设置中自定义录制与开机自启（`LaunchAtLogin-Modern`）。
- **剪贴板智能感知**：呼出面板或粘贴到搜索框时，自动识别剪贴板中的时间戳、日期、JSON、URL 编码、Base64 等内容并一键路由/填入对应工具。
- **插件化架构**：所有工具均实现统一 `DevTool` 协议并通过 `ToolRegistry` 注册，新增工具完全解耦。

---

## 内置工具

| 快捷键 | 工具名称 | 核心功能 |
| :---: | :--- | :--- |
| `⌘1` | **Unix 时间戳** | 实时秒级走时与开关；支持 10 位秒 / 13 位毫秒时间戳、ISO 8601 以及 `2026-12-22 11`、`2026/12/22 11`、`2026年12月22日 11时` 等年月日时字符串双向解析；支持多时区与一键复制。 |
| `⌘2` | **JSON 解析** | 2/4 空格格式化、压缩（Minify）、转义 / 去转义、行/列号级语法错误定位；支持原生 `NSTextView` 语法高亮代码视图与可折叠树形视图（Outline）切换。 |
| `⌘3` | **URL 编解码** | 实时双向 URL Encode / Decode，支持完整参数编码与仅编码特殊字符切换，并自动将 Query 参数解析为 Key-Value 表格。 |
| `⌘4` | **翻译** | macOS 15+ 优先支持系统原生离线翻译（`Translation`），兼容自定义 OpenAI / DeepL 接口（API Key 安全存储于系统钥匙串），提供中英互译与编程变量命名建议（camelCase / snake_case / PascalCase / kebab-case / CONSTANT_CASE）。 |
| `⌘5` | **Base64 转换** | 实时双向 UTF-8 文本与 Base64 互转，支持标准与 URL-Safe 模式切换。 |
| `⌘6` | **UUID / 哈希** | 批量生成 UUID v4（支持大小写与连字符开关），以及基于 `CryptoKit` 实时计算 MD5、SHA-1、SHA-256、SHA-512 摘要。 |

---

## 快捷键一览

| 快捷键 | 功能 |
| :--- | :--- |
| `⌥ Space` | 全局呼出 / 隐藏 DevBox 面板（可在设置中修改） |
| `⌘K` | 聚焦顶部搜索框（支持工具搜索与粘贴内容自动识别） |
| `⌘1` ~ `⌘6` | 快速切换对应工具 |
| `⌘↑` / `⌘↓` | 上下切换工具 |
| `⌘⇧C` | 一键复制当前工具主输出结果并隐藏面板 |
| `Esc` | 隐藏面板至菜单栏（有设置弹窗时优先关闭弹窗） |

---

## 目录结构

```text
devbox/
├── Package.swift                  # Swift Package 配置 (macOS 14+, Swift 5.9+)
├── Assets/                        # 应用图标源文件与 AppIcon.icns
├── scripts/
│   ├── build_app.sh               # Release 编译、资源打包与签名脚本
│   └── generate_icon.swift        # 1024x1024 应用图标生成脚本
├── Sources/DevBox/
│   ├── App/                       # 应用入口、AppDelegate 与 Info.plist
│   ├── Core/
│   │   ├── Clipboard/             # 剪贴板智能识别与路由引擎
│   │   ├── Registry/              # DevTool 协议与 ToolRegistry 注册中心
│   │   ├── Storage/               # Keychain 密钥安全存储
│   │   ├── Theme/                 # 浅色/深色自适应主题色板
│   │   └── Window/                # FloatingPanel、PanelManager 与内存监控
│   ├── UI/                        # 顶栏、侧边栏、主容器、设置页与原生组件
│   └── Tools/                     # 6 个独立工具模块
└── Tests/DevBoxTests/             # 核心解析与路由单元测试
```

---

## 环境要求与构建运行

- **系统要求**：macOS 14.0 (Sonoma) 及以上（系统原生离线翻译需 macOS 15.0+）
- **开发工具**：Swift 5.9+ / Xcode 15+

### 运行单元测试

```bash
swift test
```

### 打包为 `DevBox.app` 并运行

```bash
bash scripts/build_app.sh
open build/DevBox.app
```

> 如需重新生成应用图标，可运行 `swift scripts/generate_icon.swift` 后再执行 `bash scripts/build_app.sh`。
