# Rex / frex ショートカット集

Rex（ターミナルマルチプレクサ）と frex（Rex 上のファイルツリー/ビューア）のショートカットをまとめる。
設定は `home.nix` で管理している。設定の管理方法と、新しい環境での手順は、末尾の「設定の管理」を参照。

```text
セッション (session)  … プロジェクト（リポジトリ）単位
 └─ タブ (window)     … 作業の流れ単位
     └─ ペイン (block) … 1つのプロセス（Claude、シェル、frex のツリー、ビューアなど）
```

CLI では、タブを `window`、ペインを `block` と呼ぶ。この環境では、1リポジトリを1セッションで運用している。

## よく使うショートカット

| キー | 動作 |
|---|---|
| `Cmd+B` | ビューア（frex のツリー）の開閉 |
| `Shift+Q`（ビューアで） | ビューアで開いたファイルを閉じる（ビューアのペインごと） |
| `Enter`（ツリーで） | 選んだファイルを Emacs で開く（ビューアでの表示だけなら `o` / `Space`） |
| `` Ctrl+` `` | 画面下部にターミナルを表示（高さ25%のペインを追加。VS Code 風） |
| `Cmd+K` | セッションの切り替え |
| `Cmd+Opt+[` / `Cmd+Opt+]` | 戻る / 進む（Navigate Back / Forward。ペイン間の移動履歴） |

`Shift+Q` は、ビューアにフォーカスがある状態で使う。ファイルのタブを1つだけ閉じたいときは、小文字の `x` または `q` を使う。

## Rex
### この環境で設定したショートカット

`rex keymap` で確認できる、`init.lua` と frex が登録したもの。

| キー | 動作 | 設定元 |
|---|---|---|
| `Cmd+C` | ペインの選択範囲をコピー（`pane.copy`） | `home.nix`（`init.lua`） |
| `` Ctrl+` `` | フォーカス中のペインの下に、高さ25%の新しいターミナルのペインを追加（自作アクション `terminal_bottom`） | `home.nix`（`init.lua`） |
| `Cmd+B` | ファイルツリーの開閉（`frex_tree`） | `home.nix`（frex の `key` を変更） |
| `Cmd+Shift+O` | Go to File（`frex_find`） | frex |
| `Ctrl+Cmd+←` | ツリーを狭くする（`frex_tree_narrower`） | frex |
| `Ctrl+Cmd+→` | ツリーを広くする（`frex_tree_wider`） | frex |
| `Cmd+S` / `Cmd+Z` / `Cmd+Shift+Z` | 保存 / 元に戻す / やり直し（ビューアに転送） | frex |

### Rex 本体のショートカット（既定）

Rex の公式ドキュメント（Actions リファレンス）に載っている既定のショートカット。設定で `rex.bind` / `rex.unbind` すれば変更できる。アプリの **Change Shortcut…** で個別に変えた場合は、その設定が優先される。

#### ウィンドウ

| キー | 動作 | アクション名 |
|---|---|---|
| `Cmd+Shift+N` | 新しいウィンドウ | `client.window.new` |
| `Cmd+Shift+W` | ウィンドウを閉じる | `client.window.close` |
| `Ctrl+Cmd+F` | フルスクリーンの切り替え | `client.window.fullscreen.toggle` |
| `Cmd+W` | 閉じる（フォーカス中のペイン。なければ選択中のタブ、それもなければウィンドウ） | `client.close` |

#### アプリ

| キー | 動作 | アクション名 |
|---|---|---|
| `Cmd+Shift+P` | コマンドパレット | `client.palette.toggle` |
| `Cmd+,` | 設定 | `client.settings` |
| `Cmd+Shift+,` | Rex の診断 | `client.diagnostics` |
| `Cmd+Shift+U` | アップデートのインストール | `client.update.accept` |
| `Cmd+Opt+Shift+U` | アイドル時に再起動してアップデート | `client.update.accept_when_idle` |
| `Cmd+Shift+.` | 通知を消す | `client.notice.dismiss` |

#### セッション

| キー | 動作 | アクション名 |
|---|---|---|
| `Cmd+N` | 新しいセッション | `session.new` |
| `Cmd+Opt+N` | ホストを選んで新しいセッション | `session.new.on_host` |
| `Cmd+K` | セッションの切り替え | `session.switch` |
| `Cmd+Shift+T` | 最後に閉じたペインを開き直す（繰り返すとさらに前のもの） | `session.undo_close` |
| `Cmd+R` | セッション一覧の更新 | `session.refresh` |

#### タブ

| キー | 動作 | アクション名 |
|---|---|---|
| `Cmd+T` | 新しいタブ | `client.tab.new` |
| `Cmd+Opt+W` | タブを閉じる | `client.tab.close` |
| `Ctrl+Tab`、`Cmd+Shift+]` | 次のタブ | `client.tab.next` |
| `Ctrl+Shift+Tab`、`Cmd+Shift+[` | 前のタブ | `client.tab.previous` |
| `Cmd+1`〜`Cmd+9` | N番目のタブへ移動 | `client.tab.goto` |
| `Ctrl+Shift+↑` | タブを前へ移動 | `client.tab.move.backward` |
| `Ctrl+Shift+↓` | タブを後ろへ移動 | `client.tab.move.forward` |
| `Cmd+Opt+U` | 未読にする | `client.tab.unread` |

#### ペイン

| キー | 動作 | アクション名 |
|---|---|---|
| `Cmd+D`、`Cmd+Shift+→` | ペインを右に分割 | `pane.split.right` |
| `Cmd+Shift+←` | ペインを左に分割 | `pane.split.left` |
| `Cmd+Shift+D`、`Cmd+Shift+↓` | ペインを下に分割 | `pane.split.down` |
| `Cmd+Shift+↑` | ペインを上に分割 | `pane.split.up` |
| `Cmd+Enter` | ペインを最適な向きに分割 | `pane.split.auto` |
| `Cmd+Opt+←` | 左のペインへ | `pane.focus.left` |
| `Cmd+Opt+→` | 右のペインへ | `pane.focus.right` |
| `Cmd+Opt+↑` | 上のペインへ | `pane.focus.up` |
| `Cmd+Opt+↓` | 下のペインへ | `pane.focus.down` |
| `Cmd+]` | 次のペインへ | `pane.focus_next` |
| `Cmd+[` | 前のペインへ | `pane.focus_previous` |
| `Cmd+Opt+[` | 戻る（Navigate Back） | `client.navigate.back` |
| `Cmd+Opt+]` | 進む（Navigate Forward） | `client.navigate.forward` |
| `Cmd+Opt+Shift+←` | ペインを左へ移動 | `pane.move.left` |
| `Cmd+Opt+Shift+→` | ペインを右へ移動（frex のツリーを右に出すときに使う） | `pane.move.right` |
| `Cmd+Opt+Shift+↑` | ペインを上へ移動 | `pane.move.up` |
| `Cmd+Opt+Shift+↓` | ペインを下へ移動 | `pane.move.down` |
| `Cmd+Shift+Enter` | ペインを最大化 / 元に戻す | `pane.zoom` |
| `Cmd+W` | ペインを閉じる | `pane.close` |
| `Cmd+Opt+Enter` | ペインをフローティングにする | `pane.float` |
| `Cmd+Opt+M` | フローティングを最小化 | `pane.minimize_floating` |
| `Cmd+Opt+Shift+Enter` | すべてのフローティングを最小化 | `pane.minimize_all_floating` |
| `Cmd+Shift+G` | ディレクトリへ移動 | `pane.go_to_directory` |
| `Cmd+P` | Go to Anything | `pane.go_to` |
| `Ctrl+Cmd+I` | パスを入力に挿入 | `pane.insert_path` |
| `Cmd+⌫`、`Cmd+←`、`Cmd+→`、`Opt+←`、`Opt+→` | 行の削除 / 行頭 / 行末 / 単語単位の移動をターミナルへ送る | `pane.send_key` |
| `Cmd+↑` | 前のプロンプトへジャンプ | `client.prompt.previous` |
| `Cmd+↓` | 次のプロンプトへジャンプ | `client.prompt.next` |
| `Cmd+PageUp` | 1ページ上へスクロール | `client.scroll.page_up` |
| `Cmd+PageDown` | 1ページ下へスクロール | `client.scroll.page_down` |
| `Cmd+Home` | 先頭へスクロール | `client.scroll.top` |
| `Cmd+End` | 末尾へスクロール | `client.scroll.bottom` |
| `Cmd+Y` | Quick Look | `client.quick_look` |
| `Cmd+Shift+C` | コピーモードに入る | `pane.copy_mode.enter` |

#### 検索

| キー | 動作 | アクション名 |
|---|---|---|
| `Cmd+F` | 検索 | `client.find.open` |
| `Cmd+G` | 次を検索 | `client.find.next` |
| `Cmd+Shift+G` | 前を検索 | `client.find.previous` |

#### 表示

| キー | 動作 | アクション名 |
|---|---|---|
| `Cmd+Shift+=`、`Cmd+=` | 文字を大きく | `client.font.increase` |
| `Cmd+-` | 文字を小さく | `client.font.decrease` |
| （`Cmd+1`〜`Cmd+9`） | 文字サイズを戻す | `client.font.reset` |
| `Cmd+/` | サイドバーの開閉 | `client.sidebar.toggle` |
| `Cmd+.` | アクティビティの開閉 | `client.sidebar.activity.toggle` |
| `Cmd+Opt+F` | タブのフィルタにフォーカス | `client.sidebar.filter.focus` |
| `Cmd+Shift+S` | ツールバーのレイアウト切り替え | `client.tab_style.toggle` |
| `Cmd+Opt+T` | ツールバーを表示 | `client.toolbar.reveal` |
| `Cmd+Opt+Shift+T` | ペインのヘッダーを表示 | `client.pane_header.reveal` |

#### コピーモード（`Cmd+Shift+C` で開始）

| キー | 動作 |
|---|---|
| `h` `j` `k` `l`、矢印 | カーソル移動 |
| `w` / `b` / `e`（大文字はWORD単位） | 単語単位の移動 |
| `0` / `^` / `$` | 行頭 / 最初の文字 / 行末 |
| `H` / `M` / `L` | 画面の上 / 中央 / 下 |
| `Ctrl+U` / `Ctrl+D` | 半ページ上 / 下 |
| `Ctrl+B` / `Ctrl+F`、`PageUp` / `PageDown` | 1ページ上 / 下 |
| `g` / `G` | 先頭 / 末尾 |
| `v` / `V` / `Ctrl+V` | 選択（文字 / 行 / 矩形） |
| `o` | 選択範囲の端を入れ替える |
| `y` / `Enter` | コピー（yank） |
| `D` | 行末までコピー |
| `/` / `?`、`n` / `N` | 検索、次 / 前の一致 |
| `f` / `F` / `t` / `T`、`;` / `,` | 1文字検索、その繰り返し |
| 数字 | 繰り返し回数 |
| `Esc` / `q` | コピーモードを終了 |

注意: キーの一覧は Rex のドキュメントにある既定のキー名（`shift+6` など）を読みやすく書き直したもの。各キーの動作の説明は、Vim と同じ動きを前提にした推測で、実機では確認していない。


### よく使う CLI

| コマンド | 内容 |
|---|---|
| `rex session rename <名前>` | セッション名を変更する |
| `rex window new <名前> -c <ディレクトリ>` | 作業ディレクトリを指定して、新しいタブを作る |
| `rex block ls` | ペインの一覧を表示する |
| `rex block close` | ペインを閉じる |
| `rex do frex_tree` | ファイルツリーの開閉を実行する |
| `rex config reload` | 設定ファイルを再読み込みする |

## frex

### 全体

| キー | 動作 |
|---|---|
| `Cmd+B` | ツリーを開く。開いていてフォーカスがなければフォーカスする。フォーカスがあれば閉じる |
| `Cmd+Shift+O` | Go to File（どのペインからでも使える） |

### ツリー

| キー | 動作 |
|---|---|
| `j` / `k`、`↓` / `↑` | 上下に移動する |
| `→`（`l`） / `←`（`h`） | フォルダを開く、または下へ移動 / 閉じる、または上へ移動 |
| `Enter` / `e` | ファイルを Emacs（ターミナル版）で開く。終了するとビューアに戻る（フォルダの開閉は `→` / `←`） |
| `o` / `Space` | ファイルを開く（フォーカスはツリーに残す） |
| `d` | HEAD との diff をビューアで開く |
| `p` | インラインプレビュー（`v` で内容 / diff の切り替え、`J` / `K` でスクロール） |
| `/` | Go to File（あいまい検索） |
| `c` | 変更のあるファイルだけを表示する |
| `b` | `main` との差分を表示する（もう一度押すと HEAD との比較に戻る） |
| `i` | ignored ファイルの表示を切り替える |
| `n` | `+/−` の行数表示を切り替える |
| `f` | ターミナルのディレクトリへの追従を切り替える |
| `u` / `C` | ルートを1つ上へ / 選択中のフォルダをルートにする |
| `r` | 更新する |
| `?` | キー一覧を表示する |
| `q` | ツリーを閉じる |

### ビューア

| キー | 動作 |
|---|---|
| `j` / `k` | ハイライト行を移動する |
| `Space` / `b`、`g` / `G` | ページ送り、先頭 / 末尾へ移動 |
| `←` / `→` | 横スクロール |
| `[` / `]`、`Tab`、`1`〜`9` | タブを切り替える（ツリーの選択も追従する） |
| **`x` / `q`** | **開いているファイルのタブを閉じる** |
| **`Q`** | **ビューアのペインごと閉じる**（`Ctrl+C` でも可） |
| `Esc` | ツリーに戻る |
| `d` | diff（HEAD または `main`）の表示 / ファイル表示の切り替え |
| `m` | Markdown のプレビュー / ソースの切り替え |
| `w` | 長い行を折り返す |
| `/`、`n` / `N` | 検索、次 / 前の一致 |
| `e` / `Enter` / `i` | Emacs（ターミナル版）で開く（`external_editor = true` のため、内蔵エディタは使わない） |
| `E` | Emacs（ターミナル版）で開く。カーソル行で開き、終了するとビューアに戻る（`home.nix` の `frexLauncher` が `VISUAL` を設定） |
| `o` | デフォルトのアプリで開く |
| `r` | 再読み込み |
| `?` / `F1` | キー一覧を表示する |

### 編集モード（ビューアで `e` を押した後）

| キー | 動作 |
|---|---|
| `Esc` | 編集を止める |
| `Cmd+S` / `Ctrl+S` | 保存 |
| `Cmd+Z` / `Ctrl+Z`、`Cmd+Shift+Z` / `Ctrl+Y` | 元に戻す、やり直し |
| `Ctrl+C` / `Ctrl+X` / `Cmd+V`（`Ctrl+V`） | コピー、切り取り（選択なしなら行全体）、貼り付け |
| `Shift+矢印`、ドラッグ、ダブルクリック | 範囲選択 |
| `Opt+←` / `Opt+→`、`Opt+⌫` | 単語単位の移動、削除 |
| `Home` / `End`、`Ctrl+A` / `Ctrl+E` | 行頭、行末（`Ctrl+Home` / `Ctrl+End` は先頭 / 末尾） |
| `Tab` / `Shift+Tab` | インデント / アウトデント |
| `Ctrl+D` | 行（または選択範囲）を複製する |
| `Ctrl+/` | コメントの切り替え |
| `Opt+Shift+↑` / `Opt+Shift+↓` | 行を移動する |
| `Ctrl+K` / `Ctrl+U` | 行末まで / 行頭まで削除 |
| `Ctrl+F`、`Ctrl+G` / `Shift+Ctrl+G` | 検索、次 / 前の一致 |
| `Ctrl+PgUp` / `Ctrl+PgDn` | タブを切り替える |

### Go to File（あいまい検索）

| キー | 動作 |
|---|---|
| `↑` / `↓`、`Ctrl+P` / `Ctrl+N` | 移動する |
| `Enter` | ビューアで開き、ツリーでも選択する |
| `Tab` | ツリーで選択するだけ（ビューアでは開かない） |
| `Ctrl+U` / `Ctrl+W` | 入力を消す / 1単語消す |
| `Esc` | キャンセル |

`Day.java:42` のように `:行番号` を付けると、その行で開く。

## 設定の管理

### 管理しているファイル

| ファイル | 管理方法 |
|---|---|
| `~/.config/rex/init.lua`（キーバインド、`` Ctrl+` `` のアクション、frex の設定） | `home.nix`（`xdg.configFile."rex/init.lua"`） |
| `~/.config/rex/frex.lua`（frex 本体を指すローダー） | `home.nix` |
| `~/.config/frex/keys.conf`（ツリーの `Enter` を Emacs で開く設定） | `home.nix` |
| `rex/themes/catppuccin-mocha-crust.conf` | このリポジトリ。Catppuccin Mocha の背景色だけを `#11111b`（crust）にした、Ghostty 形式のテーマ |

どれも `home-manager switch` で反映される。変更したあとは `rex config reload` を実行するか、Rex を再起動する。すでに開いているツリーとビューアは、閉じて開き直す。

### 設定画面で行う設定（ファイルでは管理できない）

2026-12 時点の Rex では、`init.lua` の `rex.set` で書ける設定は再開ルールだけ。テーマとフォントは設定画面からアプリ内に保存されるため、新しい環境では手動で設定する。

- テーマ: Settings > Themes > Import Theme で `rex/themes/catppuccin-mocha-crust.conf` を読み込み、選択する
- フォント: Settings > Terminal > Typography
  - Terminal font: Menlo（JetBrains Mono は一覧に出なかったため）
  - Font style: Bold
  - Font size: 14 pt
  - Line height: 5 %
- フォーカス中のペインを目立たせる設定: Settings > Interface > Panes を開き、**Customize panes** から **Active Pane** のページへ進む（「Active Pane」は Interface 直下の項目ではなく、Panes のページから開く下位ページ）
  - Highlight active pane edges: オン（フォーカス中のペインの縁を、タイトル部を含めて囲む）
  - Highlight color: 黄色（Catppuccin の yellow）
  - Highlight opacity: 100 %
  - Animate active pane highlight: Move（フォーカスを移すと、枠が移動先へ滑る）

### frex

- `install.sh` は Nix 管理の `init.lua` に追記できないため使わない。本体は `fetchFromGitHub`（rev 固定）、Python は Pygments 入りの Nix のものを使う。新しい環境でも `home-manager switch` だけで揃う。
- 更新するときは、`home.nix` の `frexSrc` の `rev` と `hash` を書き換える。`hash` の求め方は `home.nix` のコメントを参照。
- `home.nix` の `frexRoot` で、frex のソースに次の2つを足している。
  - ビューアに `VISUAL`（Emacs）を届けるラッパー
  - Emacs を終了したら、ビューアのタブを閉じてツリーに戻る数行の書き換え（`viewer.py` の `external_edit`）

  書き換えは、対象の行が見つからないとビルドが失敗する。frex を更新したら、ビルドが通るか確認する。
- キーを変える場合は、`home.nix` の `frex/keys.conf` を編集する（例: `close = x q cmd+w`）。ペイン内で `?` を押すと、現在のキーが表示される。
- ツリーの幅と左右の位置は `~/.local/state/frex/settings.json` に保存される。幅を戻すときは `tree_width` を消す。ツリーを右に出したいときは、Move Pane Right（`Cmd+Opt+Shift+→`）で動かす。

### 移行元（Herdr / Ghostty）で移さなかったもの

- Ghostty の `font-size = 16` と `adjust-cell-height = 10%`: 上記のフォント設定を意図して選んだ。
- Ghostty の透過・ブラー・パディング・スクロールバック、Herdr のキーやカスタムコマンド・UI 設定: Rex に対応する設定がない。
