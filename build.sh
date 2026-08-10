#!/bin/bash
# ===========================================================================
# RailGo for macOS - 编译打包脚本
# Copyright © 2026 AZ Studio. All rights reserved.
#
# 用法:
#   chmod +x build.sh
#   ./build.sh
#
# 说明:
#   此脚本会编译两个版本的可执行文件（x86_64 和 arm64），
#   组装 .app 应用包，并生成两个 DMG 安装镜像。
#   最终的 DMG 文件会放在 MacOS 文件夹根目录下。
# ===========================================================================

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  RailGo for macOS - 编译打包脚本${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""

# 路径定义
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$SCRIPT_DIR/RailGo"
BUILD_DIR="$SCRIPT_DIR/build"
OUTPUT_DIR="$SCRIPT_DIR"

# SDK 路径
SDK=$(xcrun --show-sdk-path)
echo -e "${GREEN}[信息]${NC} SDK 路径: $SDK"
echo -e "${GREEN}[信息]${NC} 项目路径: $PROJECT_DIR"
echo ""

# 创建 build 目录
mkdir -p "$BUILD_DIR"

# ===========================================================================
# 步骤 1: 编译 x86_64 (Intel) 版本
# ===========================================================================
echo -e "${YELLOW}========== 步骤 1/6: 编译 x86_64 (Intel) 版本 ==========${NC}"

# 尝试编译 x86_64 版本
# 如果是 Intel Mac，原生编译即可；如果是 M 系列 Mac，使用 -target 交叉编译
ARCH=$(uname -m)
echo -e "${GREEN}[信息]${NC} 当前架构: $ARCH"

if [ "$ARCH" = "x86_64" ]; then
    # Intel Mac - 原生编译
    echo -e "${GREEN}[编译]${NC} 原生编译 x86_64..."
    swiftc -O \
        -sdk "$SDK" \
        -framework SwiftUI -framework Cocoa \
        -parse-as-library \
        "$PROJECT_DIR"/Sources/*.swift \
        "$PROJECT_DIR"/Views/*.swift \
        -o "$BUILD_DIR/RailGo_x86_64"
else
    # M 系列 Mac - 交叉编译
    echo -e "${GREEN}[编译]${NC} 交叉编译 x86_64..."
    swiftc -O \
        -target x86_64-apple-macosx13.0 \
        -sdk "$SDK" \
        -framework SwiftUI -framework Cocoa \
        -parse-as-library \
        "$PROJECT_DIR"/Sources/*.swift \
        "$PROJECT_DIR"/Views/*.swift \
        -o "$BUILD_DIR/RailGo_x86_64"
fi

echo -e "${GREEN}[完成]${NC} x86_64 编译成功: $BUILD_DIR/RailGo_x86_64"
file "$BUILD_DIR/RailGo_x86_64"
echo ""

# ===========================================================================
# 步骤 2: 编译 arm64 (M 系列) 版本
# ===========================================================================
echo -e "${YELLOW}========== 步骤 2/6: 编译 arm64 (M 系列) 版本 ==========${NC}"

if [ "$ARCH" = "arm64" ]; then
    # M 系列 Mac - 原生编译
    echo -e "${GREEN}[编译]${NC} 原生编译 arm64..."
    swiftc -O \
        -sdk "$SDK" \
        -framework SwiftUI -framework Cocoa \
        -parse-as-library \
        "$PROJECT_DIR"/Sources/*.swift \
        "$PROJECT_DIR"/Views/*.swift \
        -o "$BUILD_DIR/RailGo_arm64"
else
    # Intel Mac - 交叉编译
    echo -e "${GREEN}[编译]${NC} 交叉编译 arm64..."
    swiftc -O \
        -target arm64-apple-macosx13.0 \
        -sdk "$SDK" \
        -framework SwiftUI -framework Cocoa \
        -parse-as-library \
        "$PROJECT_DIR"/Sources/*.swift \
        "$PROJECT_DIR"/Views/*.swift \
        -o "$BUILD_DIR/RailGo_arm64"
fi

echo -e "${GREEN}[完成]${NC} arm64 编译成功: $BUILD_DIR/RailGo_arm64"
file "$BUILD_DIR/RailGo_arm64"
echo ""

# ===========================================================================
# 步骤 3: 组装 x86_64 .app 包
# ===========================================================================
echo -e "${YELLOW}========== 步骤 3/6: 组装 x86_64 .app 包 ==========${NC}"

APP_X86="$BUILD_DIR/RailGo-x86_64.app"
rm -rf "$APP_X86"
mkdir -p "$APP_X86/Contents/MacOS"
mkdir -p "$APP_X86/Contents/Resources"

# 复制可执行文件
cp "$BUILD_DIR/RailGo_x86_64" "$APP_X86/Contents/MacOS/RailGo"
chmod +x "$APP_X86/Contents/MacOS/RailGo"

# 复制 Info.plist
cp "$PROJECT_DIR/Info.plist" "$APP_X86/Contents/Info.plist"

# 复制资源文件
cp "$PROJECT_DIR"/Resources/AppIcon.icns "$APP_X86/Contents/Resources/"
cp "$PROJECT_DIR"/Resources/AutoBanner.png "$APP_X86/Contents/Resources/"
cp "$PROJECT_DIR"/Resources/HomeBanner.jpg "$APP_X86/Contents/Resources/"
cp "$PROJECT_DIR"/Resources/Square150x150Logo.scale-200.png "$APP_X86/Contents/Resources/"
cp "$PROJECT_DIR"/Resources/StoreLogo.png "$APP_X86/Contents/Resources/"

echo -e "${GREEN}[完成]${NC} x86_64 .app 包: $APP_X86"
echo ""

# ===========================================================================
# 步骤 4: 组装 arm64 .app 包
# ===========================================================================
echo -e "${YELLOW}========== 步骤 4/6: 组装 arm64 .app 包 ==========${NC}"

APP_ARM="$BUILD_DIR/RailGo-arm64.app"
rm -rf "$APP_ARM"
mkdir -p "$APP_ARM/Contents/MacOS"
mkdir -p "$APP_ARM/Contents/Resources"

# 复制可执行文件
cp "$BUILD_DIR/RailGo_arm64" "$APP_ARM/Contents/MacOS/RailGo"
chmod +x "$APP_ARM/Contents/MacOS/RailGo"

# 复制 Info.plist
cp "$PROJECT_DIR/Info.plist" "$APP_ARM/Contents/Info.plist"

# 复制资源文件
cp "$PROJECT_DIR"/Resources/AppIcon.icns "$APP_ARM/Contents/Resources/"
cp "$PROJECT_DIR"/Resources/AutoBanner.png "$APP_ARM/Contents/Resources/"
cp "$PROJECT_DIR"/Resources/HomeBanner.jpg "$APP_ARM/Contents/Resources/"
cp "$PROJECT_DIR"/Resources/Square150x150Logo.scale-200.png "$APP_ARM/Contents/Resources/"
cp "$PROJECT_DIR"/Resources/StoreLogo.png "$APP_ARM/Contents/Resources/"

echo -e "${GREEN}[完成]${NC} arm64 .app 包: $APP_ARM"
echo ""

# ===========================================================================
# 步骤 5: 生成 x86_64 DMG 镜像
# ===========================================================================
echo -e "${YELLOW}========== 步骤 5/6: 生成 x86_64 DMG 镜像 ==========${NC}"

DMG_X86="$OUTPUT_DIR/RailGo-0.0.1.0-Beta1-Intel-x86_64.dmg"
rm -f "$DMG_X86"

# 创建临时 DMG 目录
DMG_STAGING="$BUILD_DIR/dmg_x86_staging"
rm -rf "$DMG_STAGING"
mkdir -p "$DMG_STAGING"

# 复制 .app 和 Applications 快捷方式
cp -R "$APP_X86" "$DMG_STAGING/"
ln -s /Applications "$DMG_STAGING/Applications"

# 创建 DMG
hdiutil create -volname "RailGo Intel" \
    -srcfolder "$DMG_STAGING" \
    -ov -format UDZO \
    "$DMG_X86"

# 清理临时目录
rm -rf "$DMG_STAGING"

echo -e "${GREEN}[完成]${NC} x86_64 DMG: $DMG_X86"
echo ""

# ===========================================================================
# 步骤 6: 生成 arm64 DMG 镜像
# ===========================================================================
echo -e "${YELLOW}========== 步骤 6/6: 生成 arm64 DMG 镜像 ==========${NC}"

DMG_ARM="$OUTPUT_DIR/RailGo-0.0.1.0-Beta1-AppleSilicon-arm64.dmg"
rm -f "$DMG_ARM"

# 创建临时 DMG 目录
DMG_STAGING="$BUILD_DIR/dmg_arm_staging"
rm -rf "$DMG_STAGING"
mkdir -p "$DMG_STAGING"

# 复制 .app 和 Applications 快捷方式
cp -R "$APP_ARM" "$DMG_STAGING/"
ln -s /Applications "$DMG_STAGING/Applications"

# 创建 DMG
hdiutil create -volname "RailGo Apple Silicon" \
    -srcfolder "$DMG_STAGING" \
    -ov -format UDZO \
    "$DMG_ARM"

# 清理临时目录
rm -rf "$DMG_STAGING"

echo -e "${GREEN}[完成]${NC} arm64 DMG: $DMG_ARM"
echo ""

# ===========================================================================
# 完成
# ===========================================================================
echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  编译打包完成！${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""
echo -e "${GREEN}输出文件:${NC}"
echo "  Intel 版 DMG:   $DMG_X86"
echo "  Apple 版 DMG:   $DMG_ARM"
echo ""
echo -e "${GREEN}文件大小:${NC}"
ls -lh "$DMG_X86" "$DMG_ARM"
echo ""
