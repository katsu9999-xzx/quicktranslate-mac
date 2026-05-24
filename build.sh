#!/usr/bin/env bash
# QuickTranslate ビルドスクリプト
# - swiftc で全 Sources/ を一括コンパイル
# - .app バンドル化
# - ad-hoc 署名（開発者証明書なしで Accessibility / Translation を使うため）
#
# Usage: ./build.sh
# Output: build/QuickTranslate.app

set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="QuickTranslate"
BUNDLE_ID="com.my-home.QuickTranslate"
BUILD_DIR="build"
APP_DIR="${BUILD_DIR}/${APP_NAME}.app"
MACOS_DIR="${APP_DIR}/Contents/MacOS"
RES_DIR="${APP_DIR}/Contents/Resources"

echo "==> Cleaning previous build"
rm -rf "${BUILD_DIR}"
mkdir -p "${MACOS_DIR}" "${RES_DIR}"

echo "==> Compiling Swift sources"
# -parse-as-library: @main 構造体 + 他ファイル群を正しく解釈させるために必須
# -O: リリース最適化
# -target: macOS 15 以上（Translation framework が macOS 15+）
swiftc \
    -parse-as-library \
    -O \
    -target arm64-apple-macos15.0 \
    -framework AppKit \
    -framework SwiftUI \
    -framework Carbon \
    -framework Translation \
    -framework Vision \
    -framework CoreGraphics \
    -o "${MACOS_DIR}/${APP_NAME}" \
    Sources/*.swift

echo "==> Copying Info.plist"
cp Resources/Info.plist "${APP_DIR}/Contents/Info.plist"

echo "==> ad-hoc codesign"
codesign --force --deep --sign - "${APP_DIR}"

echo "==> Build complete: ${APP_DIR}"
echo ""
echo "Next:"
echo "  ./install.sh   # ~/Applications/ + /Applications/ に配置 + LaunchAgent 登録"
