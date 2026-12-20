# RailGo For Mac

> RailGo 铁路出行查询助手的 macOS 原生客户端。提供车次查询、车站信息、站到站查询、动车组交路、列车图鉴等一站式铁路出行信息服务。

[![License](https://img.shields.io/badge/license-Free-blue.svg)](#许可证)
[![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey.svg)](#系统要求)
[![Version](https://img.shields.io/badge/version-0.1.0.0-green.svg)](#版本信息)

## ✨ 功能特色

| 功能 | 说明 |
|------|------|
| 🚄 **动车组交路** | 查询动车组配属和运行交路信息（新版 emu 接口） |
| 🔍 **车次查询** | 查询时刻、开行日、停靠站、**检票口 / 停台 / 出站口**、**正晚点**、运行交路 |
| 🖼️ **列车车厢图** | 一键查看动车组编组示意图、车厢分布、最高时速、定员等参数 |
| 📚 **列车图鉴** | 按车型编号 / 名称检索实拍照片库，**每行 4 张**网格浏览，点击即可在软件内查看大图 |
| 🏢 **车站信息** | 查询车站基础信息、途经车次、车站大屏候车数据 |
| ↔️ **站到站查询** | 查询两站之间的直达车次信息，支持日期选择 |
| 🎨 **个性化** | 浅色 / 深色 / 跟随系统主题，**自定义首页 Logo 颜色**，自定义背景图片 |
| 💖 **赞助** | 设置页内扫码赞助，支持项目持续维护 |
| ⚡ **原生 SwiftUI** | 原生 macOS SwiftUI 开发，启动快、内存占用低 |

## 📥 下载安装

### Apple Silicon (M1 / M2 / M3 系列)
- DMG 安装包: [`RailGo-0.1.0.0-AppleSilicon-arm64.dmg`](RailGo-0.1.0.0-AppleSilicon-arm64.dmg)

### Intel (x86_64) Mac
- DMG 安装包: [`RailGo-0.1.0.0-Intel-x86_64.dmg`](RailGo-0.1.0.0-Intel-x86_64.dmg)

### 使用说明

```bash
# 方法一：DMG 安装
# 双击打开 dmg → 将 RailGo 拖入 Applications
hdiutil attach RailGo-0.1.0.0-AppleSilicon-arm64.dmg
# 然后在 Finder 中完成安装

# 首次运行移除隔离属性（解决"无法打开"提示）
xattr -dr com.apple.quarantine /Applications/RailGo.app

# 启动
open /Applications/RailGo.app
```

## 🖥️ 系统要求

- **操作系统**: macOS 14 (Sonoma) 及以上
- **架构**: Apple Silicon (arm64) / Intel (x86_64) 双架构通用
- **网络**: 需要互联网连接以获取实时铁路数据

## 🔌 数据接口

本版本已全面切换到 **新版 API**，接口说明见项目根目录：

| 文档 | 覆盖接口 |
|------|---------|
| `新版API接口.txt` | 车次主数据 `getTrainMain`、车次检票口/停台/出站口 `getExit`、车次正晚点 `getTrainDelayAll`、列车车厢图 `getCoachPic`、动车组交路 `emu.railgo.../api/query` |
| `列车图鉴API.txt` | 车型搜索 `model_search.php`（车型详情、参考照片、车厢内/外部照片数量） |

> 说明：车站查询、车站大屏、车次预搜索等新版文档未提供替代方案的辅助接口继续沿用既有服务。

## 🛠️ 自行构建

### 前置条件
- macOS 14+
- Xcode 15+ 或 Xcode Command Line Tools
- Swift 5.9+

### 一键构建 (推荐)
```bash
cd MacOS
chmod +x build.sh
./build.sh
```

`build.sh` 会依次：

1. 运行站到站查询输入校验的逻辑自检（`tools/test_station_validator.swift`）
2. 编译 `x86_64`（Intel）与 `arm64`（Apple Silicon）两个可执行文件
3. 组装 `build/x86_64/RailGo.app` 与 `build/arm64/RailGo.app`
   （应用名统一为 `RailGo.app`，不再带 `-arm64` / `-x86_64` 架构后缀）
4. 清除隔离属性并对两个 `.app` 做 ad-hoc 签名
   （Apple Silicon 要求 arm64 可执行文件必须有代码签名，否则系统会拒绝执行；
   如需对外分发并通过 Gatekeeper，请改用 Developer ID 证书签名并公证）
5. 生成 DMG 安装背景图（欢迎页 + 拖拽箭头 + 安装指引）并打包
   `RailGo-0.1.0.0-Intel-x86_64.dmg` 与 `RailGo-0.1.0.0-AppleSilicon-arm64.dmg`
   （构建时通过 Finder 脚本写入窗口大小、图标位置与背景图，用户打开即是安装引导页）

> 仅重新打包 DMG（跳过编译）：`./build.sh --dmg-only`

### 手动构建

```bash
cd MacOS

# 1. 编译 arm64 (Apple Silicon)
SDK=$(xcrun --show-sdk-path)
swiftc -O -sdk "$SDK" -target arm64-apple-macosx14.0 \
    -framework SwiftUI -framework Cocoa -parse-as-library \
    RailGo/Sources/*.swift RailGo/Views/*.swift \
    -o build/RailGo_arm64

# 2. 编译 x86_64 (Intel)
swiftc -O -sdk "$SDK" -target x86_64-apple-macosx14.0 \
    -framework SwiftUI -framework Cocoa -parse-as-library \
    RailGo/Sources/*.swift RailGo/Views/*.swift \
    -o build/RailGo_x86_64

# 3. 制作 .app 并签名（Ad-Hoc）
# 参见 build.sh 脚本中的详细步骤
```

### 项目结构
```
MacOS/
├── RailGo/                      # 源代码目录
│   ├── Sources/                 # 核心逻辑
│   │   ├── RailGoApp.swift      # App 入口
│   │   ├── AppState.swift       # 全局状态管理（主题 / 背景）
│   │   ├── ApiService.swift     # API 请求层（新版接口）
│   │   ├── Models.swift         # 数据模型 + 2026 版车次分类
│   │   ├── DataSourceManager.swift # 在线/离线数据源与 SQLite 查询
│   │   ├── StationQueryValidator.swift # 站到站查询输入校验（纯逻辑，可单测）
│   │   └── ColorExtension.swift # Color 十六进制互转
│   ├── Views/                   # SwiftUI 视图层
│   │   ├── ContentView.swift    # 主窗口（侧边栏 + 详情）
│   │   ├── HomeView.swift       # 首页
│   │   ├── TrainQueryView.swift # 车次查询（车厢图入口 / 时刻表）
│   │   ├── CoachPicView.swift   # 列车车厢图弹窗
│   │   ├── TrainGalleryView.swift # 列车图鉴（4 列照片墙）
│   │   ├── PhotoViewer.swift    # 应用内图片查看器
│   │   ├── StationInfoView.swift# 车站信息
│   │   ├── StationToStationView.swift # 站到站
│   │   ├── EMURoutingView.swift # 动车组交路
│   │   ├── SettingsView.swift   # 设置页（含赞助二维码 / 鸣谢入口）
│   │   ├── AcknowledgementsView.swift # 鸣谢页
│   │   └── MemorialTicketView.swift # 纪念车票
│   ├── Resources/               # 资源文件（图标、Banner、赞助二维码）
│   └── Info.plist               # Bundle 配置
├── build/                       # 构建输出（不入库）
│   ├── arm64/RailGo.app         # Apple Silicon .app
│   └── x86_64/RailGo.app        # Intel .app
├── tools/                       # 构建与测试辅助脚本
│   ├── make_dmg_background.py   # 生成 DMG 安装引导背景图
│   ├── set_dmg_layout.applescript # 写入 DMG 窗口布局（图标位置 / 背景图）
│   └── test_station_validator.swift # 站到站查询输入校验自测
├── RailGo-*.dmg                 # DMG 发行包
├── build.sh                     # 一键构建脚本
├── 新版API接口.txt              # 新版接口说明文档
├── 列车图鉴API.txt              # 列车图鉴接口文档
├── README.md
├── CHANGELOG.md
└── .gitignore
```

## 📝 2026 版车次读法

软件内的车次分类已同步《2026版全国铁路列车车次编排规定（旅客列车）》：

| 车次 | 读法 | 类别 | 说明 |
|------|------|------|------|
| G | 高 | 高速旅客列车 | 复兴号动车组列车，最高 350km/h |
| X | 新 | 高速旅客列车 | 复兴号动车组列车，350km/h 以上 |
| T | 特 | 动车组列车 | 最高 300km/h |
| K | 快 | 动车组列车 | 200~250km/h |
| D | 动 | 动集旅客列车 | 动力集中动车组列车，200km/h 及以下 |
| C | 城 | 城际旅客列车 | 城际铁路动车组列车，200km/h 及以下 |
| S | 市郊 | 市郊(域)旅客列车 | 160km/h 及以下 |
| Z | 读英文Z | 普速旅客列车 | 快速旅客列车，最高 160km/h |
| N | 读英文N | 普速旅客列车 | 快速旅客列车，最高 140km/h |
| V | 读英文V | 普速旅客列车 | 普速旅客列车，最高 120km/h |
| Y | 游 | 普速旅游列车 | 普通旅客列车 / 旅游专线 |

## 🔔 重要声明

> ⚠️ **本软件完全免费使用。如果您是从任何渠道付费购买到的，那么您被骗了！**
>
> 请务必认准正版 RailGo 软件，如发现盗版行为，请发送邮件至：**report@railgo.dev**

- 官方网站: https://docs.railgo.dev/
- 隐私政策: https://docs.railgo.dev/Agreements/PrivacyTerms.html
- RailGo Center: https://center.zenglingkun.cn/
- 官方反馈交流群：**652032716**（QQ 群）

## 🐛 问题反馈

遇到问题或有建议：
1. 在设置 → 链接与功能中加入官方交流群反馈
2. 通过 GitHub Issues 提交
3. 邮件联系开发者

## 📄 许可证

本软件按"原样"提供，仅用于学习和交流目的。所有铁路相关数据版权归原数据源所有。

Copyright © 2026 AZ Studio. 保留所有权利。
