#!/usr/bin/env bash
# Übersicht 上で変更したウィジェット設定（表示/非表示・表示スクリーン）を
# リポジトリの settings/ に取り込む。実行後に git diff で差分を確認してコミットする。
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$HOME/Library/Application Support/tracesOf.Uebersicht/WidgetSettings.json"

cp "$SRC" "$REPO/settings/WidgetSettings.json"
echo "保存しました: settings/WidgetSettings.json"
git -C "$REPO" --no-pager diff --stat -- settings/
