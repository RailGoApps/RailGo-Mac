# RailGo For Mac

> RailGo 铁路出行查询助手的 macOS 原生客户端。提供车次查询、车站信息、站到站查询、动车组交路等一站式铁路出行信息服务。


## ✨ 功能特色

| 功能 | 说明 |
|------|------|
| 🚄 **动车组交路** | 查询动车组配属和运行交路信息 |
| 🔍 **车次查询** | 查询时刻、开行日、停靠站、正晚点、运行交路 |
| 🏢 **车站信息** | 查询车站基础信息、途经车次、车站大屏候车数据 |
| ↔️ **站到站查询** | 查询两站之间的直达车次信息，支持日期选择 |
| 🖼️ **个性化** | 支持浅色/深色/跟随系统主题切换，自定义背景图片 |
| ⚡ **原生 SwiftUI** | 原生 macOS SwiftUI 开发，启动快、内存占用低 |

## 📥 下载安装

### Apple Silicon (M1 / M2 / M3 系列)
- 由于目前版本为首个测试版公测，如需要下载安装可加入交流群652032716找管理员@心碎上海南
- 或发送邮件至makka_pakka2830@railgo.dev获取安装包

### Intel (x86_64) Mac
- 由于目前版本为首个测试版公测，如需要下载安装可加入交流群652032716找管理员@心碎上海南
- 或发送邮件至makka_pakka2830@railgo.dev获取安装包

### 使用说明

```bash
# 方法一：DMG 安装
# 双击打开 dmg → 将 RailGo 拖入 Applications
hdiutil attach RailGo-0.0.1.0-Beta1-AppleSilicon-arm64.dmg
# 然后在 Finder 中完成安装

# 方法二：便携版 tar.gz
tar -xzf RailGo-0.0.1.0-Beta1-AppleSilicon-arm64.tar.gz
cp -R RailGo-arm64.app /Applications/

# 首次运行移除隔离属性（解决"无法打开"提示）
xattr -dr com.apple.quarantine /Applications/RailGo-arm64.app

# 启动
open /Applications/RailGo-arm64.app
```

## 🖥️ 系统要求

- **操作系统**: macOS 14 (Sonoma) 及以上
- **架构**: Apple Silicon (arm64) / Intel (x86_64) 双架构通用
- **网络**: 需要互联网连接以获取实时铁路数据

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
│   │   ├── AppState.swift       # 全局状态管理
│   │   ├── ApiService.swift     # API 请求层
│   │   └── Models.swift         # 数据模型
│   ├── Views/                   # SwiftUI 视图层
│   │   ├── ContentView.swift    # 主窗口（侧边栏 + 详情）
│   │   ├── HomeView.swift       # 首页
│   │   ├── TrainQueryView.swift # 车次查询
│   │   ├── StationInfoView.swift# 车站信息
│   │   ├── StationToStationView.swift # 站到站
│   │   ├── EMURoutingView.swift # 动车组交路
│   │   ├── SettingsView.swift   # 设置页
│   │   └── HorizontalScrollView.swift # 自定义横向滚动
│   ├── Resources/               # 资源文件（图标、默认 Banner）
│   └── Info.plist               # Bundle 配置
├── build/                       # 构建输出（不入库）
│   ├── RailGo-arm64.app         # Apple Silicon .app
│   └── RailGo-x86_64.app        # Intel .app
├── RailGo-*.dmg                 # DMG 发行包
├── RailGo-*.tar.gz              # 便携版发行包
├── build.sh                     # 一键构建脚本
├── README.md
├── CHANGELOG.md
└── .gitignore
```

## 🔔 重要声明

> ⚠️ **本软件完全免费使用。如果您是从任何渠道付费购买到的，那么您被骗了！**
>
> 如发现盗版行为，请发送邮件至：**report@railgo.dev**

- 官方网站: https://docs.railgo.dev/
- RailGo Center: https://center.zenglingkun.cn/
- 官方反馈交流群：**652032716**（QQ 群）

## 🐛 问题反馈

遇到问题或有建议：
1. 在设置 → 关于中加入官方交流群反馈
2. 通过 GitHub Issues 提交
3. 邮件联系开发者

Copyright © 2026 AZ Studio. 保留所有权利。
