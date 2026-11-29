#!/usr/bin/env bash
# build-unsigned-ipa.sh — 从零构建 OpenMinis (Minis) 的未签名 IPA
#
# 用法:
#   ./build-unsigned-ipa.sh [源码目录]
#   源码目录默认为脚本所在目录下的 ./src（即 OpenMinis 仓库根目录，
#   必须已带子模块克隆: git clone --recurse-submodules）。
#
# 环境要求 (macOS, Apple Silicon 推荐):
#   - Xcode 26.x（工程需要 iOS 26 SDK / Swift 6.0；见 BUILDING.md）
#   - Homebrew、Python 3、网络（要下载 Alpine rootfs、Go 模块等）
#
# 产物: <源码目录>/out/Minis-<版本>-unsigned.ipa
# 依据: 仓库 BUILDING.md 的 iOS 章节，原生依赖构建顺序不可调换
#       (FFmpeg 链接 LAME，LAME 必须先构建，否则 MP3 编码被静默丢弃)。

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_ROOT="$(cd "${1:-$SCRIPT_DIR/src}" && pwd)"
CONFIGURATION="${CONFIGURATION:-Release}"
DERIVED_DATA="$SRC_ROOT/build/DerivedData"
OUT_DIR="$SRC_ROOT/out"

echo "==> 源码目录: $SRC_ROOT"
cd "$SRC_ROOT"

# ---------------------------------------------------------------------------
# 0. 前置检查
# ---------------------------------------------------------------------------
if [[ "$(uname)" != "Darwin" ]]; then
  echo "错误: 此脚本只能在 macOS 上运行 (iOS 构建需要 Xcode)。" >&2
  exit 1
fi
command -v xcodebuild >/dev/null || { echo "错误: 未找到 xcodebuild，请先安装 Xcode。" >&2; exit 1; }
command -v brew >/dev/null || { echo "错误: 未找到 Homebrew。" >&2; exit 1; }

# ---------------------------------------------------------------------------
# 1. 安装构建依赖 (BUILDING.md iOS Requirements)
#    ninja/llvm/libarchive/pkg-config: 构建 iSH 内核与 guest VDSO、解包 rootfs
#    meson: 构建 iSH;  go >= 1.25: 构建 rclone
# ---------------------------------------------------------------------------
echo "==> 安装 Homebrew 依赖…"
# meson 也走 brew：Homebrew 的 Python 是 externally-managed (PEP 668)，
# pip3 install 会直接报错中断构建。
brew install ninja llvm lld libarchive pkg-config meson
# Go 必须用 1.25.x：rclone 的间接依赖 go-json-experiment/json (2025-08 快照)
# 和 Go 1.26+ 标准库的 json v2 API 对不上（undefined: json.SkipFunc）。
# CI 里由 workflow 的 setup-go 提供 1.25；本地没有 go 时才用 brew 装。
command -v go >/dev/null || brew install go
export PATH="/opt/homebrew/opt/llvm/bin:/opt/homebrew/opt/libarchive/bin:$PATH"

# Metal Toolchain 是独立组件；缺失时构建仍能成功，但 FFmpeg 会静默丢掉
# Metal 版 yadif_videotoolbox 去隔行滤镜。下载失败不中断构建。
echo "==> 尝试安装 Metal Toolchain 组件 (失败可忽略)…"
xcodebuild -downloadComponent MetalToolchain || \
  echo "警告: Metal Toolchain 未安装，FFmpeg 将缺少 yadif_videotoolbox 滤镜，其余功能不受影响。"
xcrun -sdk iphoneos metal --version || echo "警告: metal 编译器不可用 (见上)。"

# ---------------------------------------------------------------------------
# 2. 构建期定制文件 (值留空即可编译运行，见 BUILDING.md)
# ---------------------------------------------------------------------------
if [[ ! -f src/ios/Configs/ProviderCustomization.xcconfig ]]; then
  echo "==> 生成 ProviderCustomization.xcconfig (空值模板)…"
  cp src/ios/Configs/ProviderCustomization.xcconfig.example \
     src/ios/Configs/ProviderCustomization.xcconfig
fi

# ---------------------------------------------------------------------------
# 3. 构建原生依赖 (严格按 BUILDING.md 顺序，从仓库根目录执行)
# ---------------------------------------------------------------------------
echo "==> [1/5] LAME…"
./deps/build_lame.sh                # → deps/lame-build/lib/libmp3lame.a

echo "==> [2/5] FFmpeg (LGPL 配置，勿加 --enable-gpl/--enable-nonfree)…"
./deps/build_ffmpeg.sh              # → deps/frameworks/*.framework

echo "==> [3/5] iSH 内核…"
./deps/build_ish.sh                 # → deps/libs/*.a, deps/include/, deps/resources/

echo "==> [4/5] Alpine rootfs…"
./deps/prepare_alpine_rootfs.sh     # → deps/resources/alpine-rootfs.zip

echo "==> [5/5] rclone (iOS XCFramework)…"
# rclone 的依赖 go-json-experiment/json 需要标准库的 json v2 实验 API，
# 不开 GOEXPERIMENT=jsonv2 会报 undefined: json.SkipFunc 等错误。
export GOEXPERIMENT=jsonv2
./deps/build_rclone_ios.sh          # → deps/frameworks/Rclone.xcframework

# ---------------------------------------------------------------------------
# 4. 关签名编译 App (scheme: Minis, 工程: src/ios/Minis.xcodeproj)
#    工程自带 DEVELOPMENT_TEAM 为空 + CODE_SIGNING_ALLOWED=NO 即官方文档
#    给出的命令行构建方式 (BUILDING.md)，不需要任何证书。
# ---------------------------------------------------------------------------
echo "==> xcodebuild ($CONFIGURATION, 未签名)…"
xcodebuild \
  -project src/ios/Minis.xcodeproj \
  -scheme Minis \
  -configuration "$CONFIGURATION" \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  DEVELOPMENT_TEAM="" \
  build

APP_PATH="$DERIVED_DATA/Build/Products/$CONFIGURATION-iphoneos/Minis.app"
[[ -d "$APP_PATH" ]] || { echo "错误: 未找到构建产物 $APP_PATH" >&2; exit 1; }

# ---------------------------------------------------------------------------
# 5. 打包 IPA (Payload/Minis.app) 并输出校验信息
# ---------------------------------------------------------------------------
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_PATH/Info.plist")"
mkdir -p "$OUT_DIR"
STAGE="$(mktemp -d)"
mkdir -p "$STAGE/Payload"
cp -R "$APP_PATH" "$STAGE/Payload/"
IPA_PATH="$OUT_DIR/Minis-$VERSION-unsigned.ipa"
rm -f "$IPA_PATH"
( cd "$STAGE" && zip -qry "$IPA_PATH" Payload )
rm -rf "$STAGE"

SIZE_BYTES="$(stat -f %z "$IPA_PATH")"
SHA256="$(shasum -a 256 "$IPA_PATH" | awk '{print $1}')"

echo ""
echo "================ 构建完成 ================"
echo "IPA 路径 : $IPA_PATH"
echo "版本     : $VERSION"
echo "大小     : $SIZE_BYTES bytes ($(awk -v b="$SIZE_BYTES" 'BEGIN{printf "%.1f", b/1048576}') MB)"
echo "SHA-256  : $SHA256"
echo "==========================================="
