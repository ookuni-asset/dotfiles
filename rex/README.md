# Rex の設定

Rex（ターミナルマルチプレクサ）の設定をまとめたディレクトリ。

## ファイル

- `~/.config/rex/init.lua`: キーバインド。このディレクトリではなく、`home.nix` で管理する
- `themes/catppuccin-mocha-crust.conf`: Catppuccin Mocha の背景色だけを `#11111b`（crust）にしたGhostty形式のテーマ。
  元は `catppuccin/ghostty` の `themes/catppuccin-mocha.conf` で、`background` の1行だけ変更している

## 設定画面で行う設定（ファイルでは管理できない）

2026-12時点のRexでは、`init.lua` の `rex.set` で書ける設定は再開ルールだけ。
テーマやフォントは設定画面からアプリ内に保存されるため、新しい環境では手動で設定する。

- テーマ: Settings > Themes > Import Theme で `themes/catppuccin-mocha-crust.conf` を読み込み、選択する
- フォント: Settings > Terminal > Typography
  - Terminal font: Menlo（JetBrains Monoは一覧に出なかったため）
  - Font style: Bold
  - Font size: 14 pt
  - Line height: 5 %

## 移行元（Herdr / Ghostty）で移さなかったもの

- Ghostty `font-size = 16`、`adjust-cell-height = 10%`: 上記の設定を意図して選んだ
- Ghostty の透過・ブラー・パディング・スクロールバック等、Herdr の navigate mode キー・`prefix+d` のカスタムコマンド・UI設定: Rexに対応する設定がない
