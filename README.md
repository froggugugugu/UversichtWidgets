# UversichtWidgets

[Übersicht](https://github.com/felixhageloh/uebersicht) で使っているウィジェットと、その設定をまとめたリポジトリです。

## 構成

```
widgets/                      # Übersicht のウィジェットフォルダ本体
├── GettingStarted.jsx        # Übersicht 同梱のサンプル（非表示に設定済み）
└── sys-stats-set.widget/     # システムモニタ一式
    ├── cpu-usage-bar.widget/ # CPU 使用率（ユーザ/システム/アイドル + ロードアベレージ）
    ├── memory-bar.widget/    # メモリ使用状況（確保/使用/圧縮/待機/空き）
    ├── top-cpu.widget/       # CPU 使用率の上位プロセス
    ├── top-mem.widget/       # メモリ使用量の上位プロセス
    └── network-speed.widget/ # ネットワーク速度（Up/Down + スパークライン）
settings/
└── WidgetSettings.json       # ウィジェットごとの表示/非表示・表示スクリーン設定
scripts/
├── install.sh                # シンボリックリンク作成 + 設定の復元
└── save-settings.sh          # 現在の設定をリポジトリに取り込む
```

`~/Library/Application Support/Übersicht/widgets` は、このリポジトリの `widgets/` へのシンボリックリンクになっています。
リポジトリ内のファイルを編集すると、そのまま Übersicht に反映されます。

## セットアップ（新しい Mac に入れるとき）

```bash
git clone https://github.com/froggugugugu/UversichtWidgets.git
cd UversichtWidgets
./scripts/install.sh
```

既に `widgets` フォルダがある場合は `widgets.backup.<日時>` という名前で退避してからリンクを作ります。

## 設定を変更したとき

Übersicht のメニューでウィジェットの表示/非表示や表示スクリーンを変えた場合は、次のコマンドで取り込んでからコミットします。

```bash
./scripts/save-settings.sh
git add settings && git commit -m "ウィジェット設定を更新"
```

## ライセンス

[MIT](LICENSE)
