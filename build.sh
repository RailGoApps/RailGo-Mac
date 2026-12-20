#!/bin/bash
# ===========================================================================
# RailGo for macOS - 编译打包脚本
# Copyright © 2026 AZ Studio. All rights reserved.
#
# 用法:
#   chmod +x build.sh
#   ./build.sh              # 完整编译 + 打包
#   ./build.sh --dmg-only   # 跳过编译，仅重新生成 DMG（复用 build/ 下已有产物）
#
# 说明:
#   此脚本会编译两个版本的可执行文件（x86_64 和 arm64），
#   组装 .app 应用包（应用名统一为 RailGo.app，不带架构后缀），
#   并生成带背景图与安装指引的 DMG 安装镜像。
#   最终的 DMG 文件会放在 MacOS 文件夹根目录下。
# ===========================================================================

set -e

# 参数：--dmg-only 表示跳过编译，直接用 build/ 下已有的编译产物重新打包
DMG_ONLY=0
for arg in "$@"; do
    case "$arg" in
        --dmg-only) DMG_ONLY=1 ;;
        *) echo "未知参数：$arg"; exit 1 ;;
    esac
done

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
BG_IMAGE="$BUILD_DIR/dmg_background.png"

# SDK 路径
SDK=$(xcrun --show-sdk-path)
echo -e "${GREEN}[信息]${NC} SDK 路径: $SDK"
echo -e "${GREEN}[信息]${NC} 项目路径: $PROJECT_DIR"

# 版本号（从 Info.plist 读取，避免多处维护）
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$PROJECT_DIR/Info.plist")
echo -e "${GREEN}[信息]${NC} 版本号: $VERSION"
echo ""

mkdir -p "$BUILD_DIR"

# ===========================================================================
# 打包辅助：清除隔离属性 + ad-hoc 签名
# 说明：
#   1) Apple Silicon 要求 arm64 可执行文件必须带有代码签名，否则系统会直接拒绝执行，
#      因此 M 系列版本必须签名；
#   2) 构建产物可能从压缩包/下载而来，会带上 com.apple.quarantine 隔离属性，
#      导致系统以 AppTranslocation 方式运行并弹出拦截提示，这里统一清除；
#   3) 本机没有开发者证书时使用 ad-hoc 签名（-），足以在本机安装运行；
#      若需要对外分发并通过 Gatekeeper，请改用 Developer ID 证书签名并做公证。
# ===========================================================================
sign_app() {
    local app_path="$1"
    xattr -cr "$app_path" 2>/dev/null || true
    if codesign --force --deep --sign - --timestamp=none "$app_path" 2>/dev/null; then
        echo -e "${GREEN}[完成]${NC} ad-hoc 签名: $app_path"
    else
        echo -e "${YELLOW}[警告]${NC} 签名失败（Intel 版仍可运行）: $app_path"
    fi
}

# ===========================================================================
# 打包辅助：组装 .app 应用包
# 说明：应用包统一命名为 RailGo.app（去掉 -arm64 / -x86_64 架构后缀），
#       架构信息只体现在 DMG 文件名上，避免用户看到 "RailGo-arm64" 这种名称。
# ===========================================================================
assemble_app() {
    local bin_path="$1"     # 可执行文件
    local app_path="$2"     # 输出 .app 路径

    /bin/rm -rf "$app_path"
    mkdir -p "$app_path/Contents/MacOS"
    mkdir -p "$app_path/Contents/Resources"

    cp "$bin_path" "$app_path/Contents/MacOS/RailGo"
    chmod +x "$app_path/Contents/MacOS/RailGo"

    cp "$PROJECT_DIR/Info.plist" "$app_path/Contents/Info.plist"

    cp "$PROJECT_DIR"/Resources/AppIcon.icns "$app_path/Contents/Resources/"
    cp "$PROJECT_DIR"/Resources/AutoBanner.png "$app_path/Contents/Resources/"
    cp "$PROJECT_DIR"/Resources/HomeBanner.jpg "$app_path/Contents/Resources/"
    cp "$PROJECT_DIR"/Resources/Banner01.jpg "$app_path/Contents/Resources/"
    cp "$PROJECT_DIR"/Resources/Banner02.jpg "$app_path/Contents/Resources/"
    cp "$PROJECT_DIR"/Resources/Square150x150Logo.scale-200.png "$app_path/Contents/Resources/"
    cp "$PROJECT_DIR"/Resources/StoreLogo.png "$app_path/Contents/Resources/"
    cp "$PROJECT_DIR"/Resources/赞助.jpg "$app_path/Contents/Resources/"

    sign_app "$app_path"
}

# ===========================================================================
# 打包辅助：清理同名残留挂载
# 说明：
#   若上一次构建失败后仍有卷宗处于挂载状态，Finder 会把新卷宗重命名为
#   「XXX 1」，导致窗口布局被写到错误的卷宗上，因此打包前先统一卸载。
# ===========================================================================
cleanup_volumes() {
    local name="$1"
    local dir base
    for dir in /Volumes/*; do
        [ -e "$dir" ] || continue
        base=$(basename "$dir")
        case "$base" in
            "$name"|"$name "[0-9]*) hdiutil detach "$dir" -force -quiet >/dev/null 2>&1 || true ;;
        esac
    done
}

# ===========================================================================
# 打包辅助：生成带背景图与安装指引的 DMG
# 说明：
#   1) 生成 640x480 背景图（欢迎标题 + 拖拽箭头 + 安装指引），存入卷宗隐藏目录 .background；
#   2) 挂载可写镜像后通过 Finder 脚本设置窗口大小、图标位置与背景图；
#   3) Finder 会把这些设置写入卷宗根目录的 .DS_Store，卸载镜像后再压缩成最终 DMG，
#      这样用户打开 DMG 时看到的就是设计好的安装界面，而不是默认的空白窗口。
# ===========================================================================
create_dmg() {
    local app_path="$1"     # 源 .app
    local dmg_out="$2"      # 输出 DMG
    local vol_name="$3"     # 卷宗显示名
    local icon_size="$4"    # 图标大小
    local idx="$5"          # 序号（用于生成互不冲突的临时文件名）

    local stage="$BUILD_DIR/.dmg_stage_$idx"
    local rw_dmg="$BUILD_DIR/.dmg_rw_$idx.dmg"
    local mount_point=""

    cleanup_volumes "$vol_name"

    /bin/rm -rf "$stage"
    /bin/rm -f "$rw_dmg" "$dmg_out"
    mkdir -p "$stage/.background"

    # 应用本体统一命名为 RailGo.app，Applications 为系统快捷方式
    cp -R "$app_path" "$stage/RailGo.app"
    ln -s /Applications "$stage/Applications"
    cp "$BG_IMAGE" "$stage/.background/background.png"

    # 第一步：创建可读写的临时镜像（UDRW），供 Finder 写入窗口布局
    hdiutil create -volname "$vol_name" -fs HFS+ -srcfolder "$stage" -ov -format UDRW "$rw_dmg" >/dev/null

    # 第二步：挂载并用 Finder 设置窗口布局
    # 说明：卷宗名含空格，必须用 plist 解析挂载点，不能用 awk 切分文本
    attach_plist=$(hdiutil attach "$rw_dmg" -nobrowse -plist)
    mount_point=$(printf '%s' "$attach_plist" | python3 -c '
import plistlib, sys
data = plistlib.loads(sys.stdin.buffer.read())
for entity in data.get("system-entities", []):
    if "mount-point" in entity:
        print(entity["mount-point"])
        break
')

    if [ -n "$mount_point" ] && osascript "$SCRIPT_DIR/tools/set_dmg_layout.applescript" "$vol_name" "$icon_size" >/dev/null 2>&1; then
        echo -e "${GREEN}[完成]${NC} DMG 窗口布局已设置: $vol_name"
    else
        echo -e "${YELLOW}[警告]${NC} Finder 自动化未成功（必要时请在「系统设置 → 隐私与安全性 → 自动化」中允许 Terminal 控制 Finder），DMG 将使用默认窗口样式"
    fi

    sleep 2

    # 校验窗口布局是否已写入 .DS_Store
    if [ -f "$mount_point/.DS_Store" ]; then
        echo -e "${GREEN}[完成]${NC} 窗口布局已写入 .DS_Store"
    else
        echo -e "${YELLOW}[警告]${NC} 未生成 .DS_Store，DMG 将使用默认窗口样式"
    fi

    # 卸载卷宗：Finder 会在此把窗口大小、图标位置、背景图写入卷宗根目录的 .DS_Store
    if [ -n "$mount_point" ]; then
        sync
        for i in 1 2 3 4 5 6 7 8; do
            if hdiutil detach "$mount_point" -quiet >/dev/null 2>&1; then
                break
            fi
            sleep 1
        done
        hdiutil detach "$mount_point" -force -quiet >/dev/null 2>&1 || true
        sleep 1
    fi

    # 第三步：压缩成最终 UDZO 镜像（.DS_Store 中的布局会被完整保留）
    local converted=0
    for i in 1 2 3; do
        if hdiutil convert "$rw_dmg" -format UDZO -o "$dmg_out" >/dev/null 2>&1; then
            converted=1
            break
        fi
        echo -e "${YELLOW}[提示]${NC} 压缩镜像重试中..."
        sleep 2
    done

    if [ "$converted" = "1" ]; then
        echo -e "${GREEN}[完成]${NC} DMG 镜像已生成: $dmg_out"
    else
        echo -e "${YELLOW}[警告]${NC} DMG 压缩失败，请检查磁盘镜像是否被占用"
    fi

    /bin/rm -f "$rw_dmg"
    /bin/rm -rf "$stage"
}

# ===========================================================================
# 步骤 0: 逻辑自检（站到站查询输入校验）
# ===========================================================================
echo -e "${YELLOW}========== 步骤 0: 逻辑自检 ==========${NC}"
if [ -f "$SCRIPT_DIR/tools/test_station_validator.swift" ]; then
    swiftc -O -parse-as-library \
        "$PROJECT_DIR/Sources/StationQueryValidator.swift" \
        "$SCRIPT_DIR/tools/test_station_validator.swift" \
        -o "$BUILD_DIR/test_station_validator" >/dev/null 2>&1
    if "$BUILD_DIR/test_station_validator"; then
        echo ""
    else
        echo -e "${RED}逻辑自检未通过，已中止构建${NC}"
        exit 1
    fi
fi

# ===========================================================================
# 步骤 1/6: 编译 x86_64 (Intel) 版本
# ===========================================================================
echo -e "${YELLOW}========== 步骤 1/6: 编译 x86_64 (Intel) 版本 ==========${NC}"

ARCH=$(uname -m)
echo -e "${GREEN}[信息]${NC} 当前架构: $ARCH"

# 应用包路径（应用名统一为 RailGo.app）
APP_X86="$BUILD_DIR/x86_64/RailGo.app"
APP_ARM="$BUILD_DIR/arm64/RailGo.app"

if [ "$DMG_ONLY" = "1" ]; then
    echo -e "${YELLOW}[跳过]${NC} 已指定 --dmg-only，复用 build/ 下已有的编译产物"
else
if [ "$ARCH" = "x86_64" ]; then
    echo -e "${GREEN}[编译]${NC} 原生编译 x86_64..."
    swiftc -O \
        -sdk "$SDK" \
        -framework SwiftUI -framework Cocoa \
        -parse-as-library \
        "$PROJECT_DIR"/Sources/*.swift \
        "$PROJECT_DIR"/Views/*.swift \
        -o "$BUILD_DIR/RailGo_x86_64"
else
    echo -e "${GREEN}[编译]${NC} 交叉编译 x86_64..."
    swiftc -O \
        -target x86_64-apple-macosx14.0 \
        -sdk "$SDK" \
        -framework SwiftUI -framework Cocoa \
        -parse-as-library \
        "$PROJECT_DIR"/Sources/*.swift \
        "$PROJECT_DIR"/Views/*.swift \
        -o "$BUILD_DIR/RailGo_x86_64"
fi

echo -e "${GREEN}[完成]${NC} x86_64 编译成功"
file "$BUILD_DIR/RailGo_x86_64"
echo ""

# ===========================================================================
# 步骤 2/6: 编译 arm64 (M 系列) 版本
# ===========================================================================
echo -e "${YELLOW}========== 步骤 2/6: 编译 arm64 (M 系列) 版本 ==========${NC}"

if [ "$ARCH" = "arm64" ]; then
    echo -e "${GREEN}[编译]${NC} 原生编译 arm64..."
    swiftc -O \
        -sdk "$SDK" \
        -framework SwiftUI -framework Cocoa \
        -parse-as-library \
        "$PROJECT_DIR"/Sources/*.swift \
        "$PROJECT_DIR"/Views/*.swift \
        -o "$BUILD_DIR/RailGo_arm64"
else
    echo -e "${GREEN}[编译]${NC} 交叉编译 arm64..."
    swiftc -O \
        -target arm64-apple-macosx14.0 \
        -sdk "$SDK" \
        -framework SwiftUI -framework Cocoa \
        -parse-as-library \
        "$PROJECT_DIR"/Sources/*.swift \
        "$PROJECT_DIR"/Views/*.swift \
        -o "$BUILD_DIR/RailGo_arm64"
fi

echo -e "${GREEN}[完成]${NC} arm64 编译成功"
file "$BUILD_DIR/RailGo_arm64"
echo ""

# ===========================================================================
# 步骤 3/6: 组装 .app 应用包（应用名统一为 RailGo.app）
# ===========================================================================
echo -e "${YELLOW}========== 步骤 3/6: 组装 .app 应用包 ==========${NC}"

assemble_app "$BUILD_DIR/RailGo_x86_64" "$APP_X86"
echo -e "${GREEN}[完成]${NC} Intel 版 .app: $APP_X86"

assemble_app "$BUILD_DIR/RailGo_arm64" "$APP_ARM"
echo -e "${GREEN}[完成]${NC} Apple Silicon 版 .app: $APP_ARM"
echo ""
fi  # DMG_ONLY

# ===========================================================================
# 步骤 4/6: 生成 DMG 背景图（欢迎页 + 安装指引）
# ===========================================================================
echo -e "${YELLOW}========== 步骤 4/6: 生成 DMG 安装背景图 ==========${NC}"

python3 "$SCRIPT_DIR/tools/make_dmg_background.py" "$BG_IMAGE" "$VERSION" "$PROJECT_DIR/Resources/RailGoLogo.png"
echo ""

# ===========================================================================
# 步骤 5/6: 生成 Intel 版 DMG
# ===========================================================================
echo -e "${YELLOW}========== 步骤 5/6: 生成 Intel 版 DMG ==========${NC}"

DMG_X86="$OUTPUT_DIR/RailGo-$VERSION-Intel-x86_64.dmg"
create_dmg "$APP_X86" "$DMG_X86" "RailGo (Intel)" 96 1
echo -e "${GREEN}[完成]${NC} Intel 版 DMG: $DMG_X86"
echo ""

# ===========================================================================
# 步骤 6/6: 生成 Apple Silicon 版 DMG
# ===========================================================================
echo -e "${YELLOW}========== 步骤 6/6: 生成 Apple Silicon 版 DMG ==========${NC}"

DMG_ARM="$OUTPUT_DIR/RailGo-$VERSION-AppleSilicon-arm64.dmg"
create_dmg "$APP_ARM" "$DMG_ARM" "RailGo (Apple Silicon)" 96 2
echo -e "${GREEN}[完成]${NC} Apple Silicon 版 DMG: $DMG_ARM"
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
echo "  应用包名称:     RailGo.app（安装后显示为 RailGo）"
echo ""
echo -e "${GREEN}文件大小:${NC}"
ls -lh "$DMG_X86" "$DMG_ARM"
echo ""
