#!/usr/bin/env bash
# QuickTranslate を再ビルドすると ad-hoc 署名ハッシュが変わり、TCC が旧バイナリのまま
# 無効化されることがある（System Settings 上は ON でも実体は別物扱い）。
# このスクリプトは TCC リセット → アプリ再起動を補助する。
#
# Usage: ./reset-permissions.sh

set -euo pipefail

APP_NAME="QuickTranslate"
BUNDLE_ID="com.my-home.QuickTranslate"
PLIST_LABEL="com.my-home.quicktranslate"

echo "==> Resetting Accessibility TCC for ${BUNDLE_ID}"
tccutil reset Accessibility "${BUNDLE_ID}" 2>&1 || true

echo "==> Restarting LaunchAgent"
launchctl bootout "gui/$(id -u)/${PLIST_LABEL}" 2>/dev/null || true
pkill -x "${APP_NAME}" 2>/dev/null || true
sleep 0.5
launchctl bootstrap "gui/$(id -u)" "${HOME}/Library/LaunchAgents/${PLIST_LABEL}.plist" 2>/dev/null || true
launchctl kickstart -k "gui/$(id -u)/${PLIST_LABEL}"

echo ""
echo "✅ Done."
echo "次の手順:"
echo "  1. ⌃T を押すと Accessibility 権限ダイアログが再度出る"
echo "  2. 「許可」をクリック"
echo "  3. 必要に応じてシステム設定で QuickTranslate を ON にする"
