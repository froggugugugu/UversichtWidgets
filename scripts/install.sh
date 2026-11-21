#!/usr/bin/env bash
# リポジトリの widgets/ を Übersicht のウィジェットフォルダとしてリンクし、
# 保存済みのウィジェット設定（表示/非表示・表示スクリーン）を復元する。
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
UB_DIR="$HOME/Library/Application Support/Übersicht"
WIDGETS_LINK="$UB_DIR/widgets"
SETTINGS_DIR="$HOME/Library/Application Support/tracesOf.Uebersicht"

osascript -e 'quit app id "tracesOf.Uebersicht"' 2>/dev/null || true
sleep 1

mkdir -p "$UB_DIR" "$SETTINGS_DIR"

if [ -L "$WIDGETS_LINK" ]; then
  rm "$WIDGETS_LINK"
elif [ -e "$WIDGETS_LINK" ]; then
  backup="$WIDGETS_LINK.backup.$(date +%Y%m%d%H%M%S)"
  echo "既存の widgets フォルダを退避: $backup"
  mv "$WIDGETS_LINK" "$backup"
fi
ln -s "$REPO/widgets" "$WIDGETS_LINK"
echo "リンク作成: $WIDGETS_LINK -> $REPO/widgets"

if [ -f "$REPO/settings/WidgetSettings.json" ]; then
  cp "$REPO/settings/WidgetSettings.json" "$SETTINGS_DIR/WidgetSettings.json"
  echo "ウィジェット設定を復元しました"
fi

open -b tracesOf.Uebersicht
