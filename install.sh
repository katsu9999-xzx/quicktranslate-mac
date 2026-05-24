#!/usr/bin/env bash
# QuickTranslate インストール (開発機 / ローカル用)
# - デフォルトは ~/Applications/QuickTranslate.app (sudo 不要)
# - --system 指定で /Applications/ に配置 (sudo 必要 / Launchpad に出る)
# - 既存稼働プロセスがあれば停止
# - LaunchAgent 登録（ログイン時自動起動 + クラッシュ自動復帰）
#
# Usage:
#   ./install.sh           # ~/Applications/ に配置
#   ./install.sh --system  # /Applications/ に配置 (sudo)

set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="QuickTranslate"
BUILT_APP="build/${APP_NAME}.app"
PLIST_LABEL="com.my-home.quicktranslate"
PLIST_PATH="${HOME}/Library/LaunchAgents/${PLIST_LABEL}.plist"

# 配置先決定
USE_SYSTEM=false
if [ "${1:-}" = "--system" ]; then
    USE_SYSTEM=true
    DEST="/Applications/${APP_NAME}.app"
else
    DEST="${HOME}/Applications/${APP_NAME}.app"
fi

if [ ! -d "${BUILT_APP}" ]; then
    echo "Error: ${BUILT_APP} not found. Run ./build.sh first."
    exit 1
fi

echo "==> Stopping running instance (if any)"
launchctl bootout "gui/$(id -u)/${PLIST_LABEL}" 2>/dev/null || true
pkill -x "${APP_NAME}" 2>/dev/null || true
sleep 0.5

echo "==> Installing to ${DEST}"
if [ "${USE_SYSTEM}" = "true" ]; then
    if [ -d "${DEST}" ]; then sudo rm -rf "${DEST}"; fi
    sudo cp -R "${BUILT_APP}" "${DEST}"
    sudo xattr -dr com.apple.quarantine "${DEST}" 2>/dev/null || true
else
    mkdir -p "${HOME}/Applications"
    if [ -d "${DEST}" ]; then rm -rf "${DEST}"; fi
    cp -R "${BUILT_APP}" "${DEST}"
    xattr -dr com.apple.quarantine "${DEST}" 2>/dev/null || true
fi

echo "==> Writing LaunchAgent: ${PLIST_PATH}"
mkdir -p "${HOME}/Library/LaunchAgents"
cat > "${PLIST_PATH}" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${PLIST_LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>${DEST}/Contents/MacOS/${APP_NAME}</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>/tmp/quicktranslate.log</string>
    <key>StandardErrorPath</key>
    <string>/tmp/quicktranslate.err.log</string>
</dict>
</plist>
EOF

echo "==> Bootstrapping LaunchAgent"
launchctl bootstrap "gui/$(id -u)" "${PLIST_PATH}"
launchctl kickstart -k "gui/$(id -u)/${PLIST_LABEL}"

sleep 1
if pgrep -x "${APP_NAME}" >/dev/null; then
    echo ""
    echo "✅ QuickTranslate is running."
    echo ""
    echo "Usage:"
    echo "  • テキスト翻訳: 任意のアプリで文字を選択 → ⌃T"
    echo "  • スクショ翻訳: ⌃⇧T → ドラッグで範囲選択"
    echo "  • メニューバーの 💬 アイコンから設定変更可"
    echo ""
    echo "起動方法:"
    echo "  • ${DEST} を Finder でダブルクリック"
    echo "  • Spotlight で「QuickTranslate」と入力"
    if [ "${USE_SYSTEM}" = "true" ]; then
        echo "  • Launchpad の「QuickTranslate」アイコン"
    else
        echo "  • Dock に固定したい場合: Finder で ${DEST} を Dock にドラッグ"
        echo ""
        echo "💡 Launchpad に表示させたい場合は: ./install.sh --system"
    fi
    echo ""
    echo "初回 ⌃T 時に Accessibility 権限のダイアログが出ます → 許可してください。"
else
    echo "⚠️  Process not running yet. Check /tmp/quicktranslate.err.log"
    tail -20 /tmp/quicktranslate.err.log 2>/dev/null || true
fi
