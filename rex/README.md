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

## frex（ファイルツリー/ビューア）

[antonarhipov/frex](https://github.com/antonarhipov/frex) を使い、`Cmd+Shift+E` で同じタブの左にプロジェクトのツリーを開く。
`install.sh` は Nix 管理の `init.lua` に追記できないため使わない。本体（`fetchFromGitHub` でrev固定）と
Pygments入りPythonは `home.nix` のNixストアから使い、`init.lua` と `frex.lua`（ローダー）も `home.nix` で管理する。
新しい環境でも `home-manager switch` だけで揃う。

- 更新: `home.nix` の `frexSrc` の `rev` と `hash` を書き換える（求め方は `home.nix` のコメント参照）
- ツリーを右に出したいときは、Rex の Move Pane Right（⌥⇧⌘→）で動かすと次回以降も右に開く

## 移行元（Herdr / Ghostty）で移さなかったもの

- Ghostty `font-size = 16`、`adjust-cell-height = 10%`: 上記の設定を意図して選んだ
- Ghostty の透過・ブラー・パディング・スクロールバック等、Herdr の navigate mode キー・`prefix+d` のカスタムコマンド・UI設定: Rexに対応する設定がない
