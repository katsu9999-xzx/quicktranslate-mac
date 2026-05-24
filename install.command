#!/usr/bin/env bash
# QuickTranslate ワンクリックインストーラ（配布用）
# 配布 ZIP 内の QuickTranslate.app をダブルクリックでインストールする想定。
# - ZIP 展開後にできる QuickTranslate.app を /Applications/ に配置
# - LaunchAgent 登録（ログイン時自動起動）
# - 完了後にメッセージ表示
#
# Usage: Finder でダブルクリック

set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="QuickTranslate"
SRC_APP=""
DEST="/Applications/${APP_NAME}.app"
PLIST_LABEL="com.my-home.quicktranslate"
PLIST_PATH="${HOME}/Library/LaunchAgents/${PLIST_LABEL}.plist"

# .app の場所を自動検出
if [ -d "./${APP_NAME}.app" ]; then
    SRC_APP="./${APP_NAME}.app"
elif [ -d "./build/${APP_NAME}.app" ]; then
    SRC_APP="./build/${APP_NAME}.app"
else
    osascript -e "display dialog \"${APP_NAME}.app が同じフォルダに見つかりません。\nZIP を解凍してから install.command をダブルクリックしてください。\" buttons {\"OK\"} default button \"OK\" with icon stop"
    exit 1
fi

echo "==> Installing ${SRC_APP} → ${DEST}"

# 実行中のプロセスを止める
launchctl bootout "gui/$(id -u)/${PLIST_LABEL}" 2>/dev/null || true
pkill -x "${APP_NAME}" 2>/dev/null || true
sleep 0.5

# /Applications/ にコピー（sudo 必要）
if [ -d "${DEST}" ]; then
    sudo rm -rf "${DEST}"
fi
sudo cp -R "${SRC_APP}" "${DEST}"
sudo xattr -dr com.apple.quarantine "${DEST}" 2>/dev/null || true

# LaunchAgent 登録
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

launchctl bootstrap "gui/$(id -u)" "${PLIST_PATH}" 2>/dev/null || true
launchctl kickstart -k "gui/$(id -u)/${PLIST_LABEL}"

sleep 1

osascript -e 'display dialog "✅ QuickTranslate のインストールが完了しました。\n\n使い方:\n• テキスト翻訳: 文字を選択 → ⌃T (Control+T)\n• スクショ翻訳: ⌃⇧T → ドラッグで範囲選択\n\n初回 ⌃T 押下時に Accessibility 権限ダイアログが出ます → 許可してください。\n\nメニューバー右上の 💬 アイコンから設定を変更できます。\nLaunchpad / Spotlight からも「QuickTranslate」で起動できます。" buttons {"OK"} default button "OK" with title "QuickTranslate Installer"'
