#!/usr/bin/env bash
# QuickTranslate 完全アンインストール
set -euo pipefail

APP_NAME="QuickTranslate"
PLIST_LABEL="com.my-home.quicktranslate"
PLIST_PATH="${HOME}/Library/LaunchAgents/${PLIST_LABEL}.plist"

echo "==> Stopping LaunchAgent"
launchctl bootout "gui/$(id -u)/${PLIST_LABEL}" 2>/dev/null || true
pkill -x "${APP_NAME}" 2>/dev/null || true

echo "==> Removing app"
sudo rm -rf "/Applications/${APP_NAME}.app" 2>/dev/null || true
rm -rf "${HOME}/Applications/${APP_NAME}.app" 2>/dev/null || true

echo "==> Removing LaunchAgent plist"
rm -f "${PLIST_PATH}"

echo "==> Removing logs"
rm -f /tmp/quicktranslate.log /tmp/quicktranslate.err.log

echo ""
echo "✅ Uninstall complete."
echo "ℹ️  Accessibility 設定の QuickTranslate エントリは手動削除してください"
echo "   (システム設定 → プライバシーとセキュリティ → アクセシビリティ)"
