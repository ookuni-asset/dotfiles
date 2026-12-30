{ config, pkgs, lib, ... }:

let
  # 別のユーザーがこのhome.nixをそのまま使えるよう、ユーザー名とホーム
  # ディレクトリはハードコードせず環境変数($USER/$HOME)から取得する。
  # home-manager switchは内部でnix-build(impure評価)を使うため
  # builtins.getEnvが機能する。ただしflake経由などpure evalで評価すると
  # getEnvは""を返して無言で壊れるため、その場合は明示的にエラーにする。
  envOrThrow = name:
    let value = builtins.getEnv name;
    in if value != "" then
      value
    else
      throw ("環境変数 $" + name + " を取得できませんでした。"
        + "home.nixはimpure評価(home-manager switch)を前提にしています。");

  # frex: Rex用のファイルツリー/ビューア(https://github.com/antonarhipov/frex)。
  # nixpkgs未収録のためrevで固定して取得する。更新するときはrevを書き換え、
  # hashは `nix-prefetch-url --unpack <archive url>` → `nix hash convert --to sri` で求める。
  # Pygments(シンタックスハイライト)入りのPythonで動かす。
  frexSrc = pkgs.fetchFromGitHub {
    owner = "antonarhipov";
    repo = "frex";
    rev = "27b3e5508b1d7096aa7e33403ef1a70016cb6966";
    hash = "sha256-d6tBVtD+lFnkwwEyt4RqSLFK6VZee47op+Mg6lxHk4U=";
  };
  frexPython = pkgs.python3.withPackages (ps: [ ps.pygments ]);
  # frexのビューアで E(大文字)を押すと$VISUAL/$EDITORでファイルを開く(未設定ならvi)。
  # git commitなどほかのツールには影響させず、frexだけEmacs(ターミナル版)で開くため、
  # 環境変数を設定してからPythonを起動するラッパーを挟む。ツリーが起動するビューアにも
  # 環境変数が引き継がれる。
  frexLauncher = pkgs.writeShellScript "frex-python" ''
    export VISUAL="${config.programs.emacs.finalPackage}/bin/emacs -nw"
    exec ${frexPython}/bin/python "$@"
  '';
  # ツリーはビューアを`rex run`で別ペインとして起動する。このとき環境変数は引き継がれない
  # (ツリー側にVISUALがあってもビューアには届かず、Eがviで開いてしまう)。
  # 一方、ツリーはビューアを動かすPythonとして、ソースの`.venv/bin/python`があればそれを使う
  # (installerのvenvの置き場所)。そこにラッパーを置いて、ビューアにもVISUALを届ける。
  #
  # あわせて、Emacsを終了したらビューアのタブも閉じてツリーに戻るよう(開いているファイルが
  # なくなればビューアのペインごと閉じる)、viewer.pyのexternal_editに数行足している。frexには設定項目がないためソースを書き換えており、
  # rev固定のソースに対する置換なので、対象の行が見つからなければビルドが失敗する
  # (frexを更新したときは、この置換が今も当たるか確認すること)。
  frexRoot = pkgs.runCommand "frex-root" { nativeBuildInputs = [ pkgs.python3 ]; } ''
    cp -r ${frexSrc} $out
    chmod -R u+w $out
    mkdir -p $out/.venv/bin
    ln -s ${frexLauncher} $out/.venv/bin/python

    python3 - "$out/frex/viewer.py" <<'PY'
    import sys
    path = sys.argv[1]
    src = open(path).read()
    old = "        d.reload()\n        # Back where you were"
    new = (
        "        d.reload()\n"
        "        # (dotfiles) Emacsを終了したら、このファイルのタブも閉じてツリーに戻る\n"
        "        self.close(self.docs.index(d), force=True)\n"
        "        self.focus_tree()\n"
        "        if not self.docs:  # 開いているファイルがなくなったら、ビューアのペインも閉じる\n"
        "            self.quitting = True\n"
        "        self.dirty = True\n"
        "        return\n"
        "        # Back where you were"
    )
    assert src.count(old) == 1, "frex: external_editの置換対象が見つかりません"
    open(path, "w").write(src.replace(old, new))
    PY
  '';

  # hunk: ターミナルdiffビューア(https://hunk.dev)。nixpkgs未収録のため、
  # hunk自身のflakeをbuiltins.getFlakeで直接参照している。lockファイルを
  # 介さないため、home-manager switchのたびにgithub:modem-dev/hunkの
  # 最新コミットを再取得する(バージョン固定はできない)。
  hunkFlake = builtins.getFlake "github:modem-dev/hunk";

in
{
  imports = [ hunkFlake.homeManagerModules.default ];

  # Home Manager needs a bit of information about you and the paths it should
  # manage.
  home.username = envOrThrow "USER";
  home.homeDirectory = envOrThrow "HOME";

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "25.11"; # Please read the comment before changing.

  # Determinate NixがnixpkgsをFlakeHubのrolling channelに向けているため、
  # home-manager本体のバージョンと実際のnixpkgsバージョンが常にズレて見えて
  # 警告が出る。実害はないため抑制する。
  home.enableNixpkgsReleaseCheck = false;

  # The home.packages option allows you to install Nix packages into your
  # environment.
  home.packages = with pkgs; [
    awscli2  # AWS CLIツール。S3やEC2などAWSサービスをターミナルから操作する
#    bat      # catコマンドの強化版。シンタックスハイライトと行番号表示つき
#    emacs   # カスタマイズした状態でインストールするためにprograms.emacsで設定
    eza      # lsコマンドの強化版。色分け表示やgitステータス表示に対応
    fd       # findコマンドの高速版。シンプルな構文でファイル検索ができる
    ffmpeg   # 動画・音声の変換ツール。yt-dlpがMP3変換(音声抽出)時に内部で利用する
    fzf      # ファジーファインダー。コマンド履歴やファイルをインタラクティブに絞り込む
    gh       # GitHub CLI。PRの作成やIssueの管理をターミナルから行う
    glow     # ターミナル上でMarkdownをレンダリングしてプレビューする
    go       # Go言語のツールチェーン(コンパイラ・go fmt・go test等)
    gopls    # Go公式のLSPサーバー。Emacsのeglotから利用する
    jq       # JSONを整形・抽出するコマンドラインツール
    nkf      # 文字コード変換ツール。Shift_JISやEUC-JPなど日本語の文字コードを判定・変換する
    nodejs   # JavaScriptのランタイム。npm/npxも含む
    phpactor # PHPのLSPサーバー。Emacsのeglotから利用する
    ripgrep  # grepコマンドの高速版。.gitignoreを自動で尊重してくれる
    rustup   # Rustツールチェーンのバージョンマネージャー。uvのPython版に相当
    ssm-session-manager-plugin # aws ssm start-sessionがPATHから探して内部で呼ぶプラグイン
    tig      # gitのTUIフロントエンド。ログやdiffをターミナル上でビジュアルに確認する
    tree     # ディレクトリ構造をツリー形式で表示する
    typescript # TypeScriptのコンパイラ(tsc)。.tsを型チェックしてJavaScriptに変換する
    typescript-language-server # tsserverをLSPプロトコルに変換するサーバー。Emacsのeglotから利用する
    uv       # Pythonのパッケージ・仮想環境マネージャー。pipより大幅に高速
    wget     # URLを指定してファイルをダウンロードする
    yt-dlp   # YouTube等の動画ダウンローダー。ffmpegと組み合わせてMP3抽出もできる
    zoxide   # cdコマンドの強化版。過去の移動履歴から頻度の高いディレクトリにジャンプできる
  ];

  home.file.".tigrc".text = ''
    set vertical-split = no
  '';

  # Karabiner-Elements: CapsLockキーをControlとして使えるようにし、
  # CapsLock本来の機能(トグル)自体はどのキーからも発動しないようにする。
  # 物理ControlキーはそのままControlとして機能するため、変換は片方向のみでよい。
  #
  # 注意: 同じ内容を~/.config/karabiner/karabiner.json内のSimple Modifications
  # (GUIで手動設定したもの)にも残したままだと、こちらのComplex Modificationsルールと
  # 二重に変換されて意図通りに動かなくなる。このルールを有効化したら、
  # Karabiner-Elements Preferences → Devices → 対象キーボード → Simple modifications
  # 内の「left_control→caps_lock」「caps_lock→left_control」の2エントリは削除すること。
  #
  # 有効化はKarabiner-Elements側のPreferences → Complex Modifications → Add ruleで
  # 初回だけ手動で行う(他のComplex Modificationsルールと同様、この「どのルールが
  # 有効か」という状態自体はNixでは管理しない)。
  home.file.".config/karabiner/assets/complex_modifications/capslock-to-control.json".text = ''
    {
      "title": "CapsLockをControlにする(CapsLock機能自体は無効化、システム全体)",
      "rules": [
        {
          "description": "CapsLockキーをControlとして送出する(実際のCapsLockトグルは発動しない)",
          "manipulators": [
            {
              "type": "basic",
              "from": {
                "key_code": "caps_lock",
                "modifiers": { "optional": ["any"] }
              },
              "to": [{ "key_code": "left_control" }]
            }
          ]
        }
      ]
    }
  '';

  # Karabiner-Elements: 外付けキーボード(vendor_id 1241 / product_id 323。
  # 下のexternal-keyboard-swap-command-option.jsonで左Command⇔左Optionの
  # 入れ替えを設定しているものと同一デバイス)専用に、
  # 物理左ControlキーをmacOSのfn(Globe)キーとして送出する。
  #
  # 背景: このデバイスでは物理CapsLockキーが既にControlとして機能する(上の
  # capslock-to-control.jsonルール、システム全体に適用)ため、物理左Controlキーが
  # 本来のControlとしては冗長になっていた。そこでこのキーボードに限り、
  # 物理左Controlキーをfnキーとして再利用する。
  #
  # device_ifで対象デバイスを絞っているため、他のキーボード(内蔵キーボード等)の
  # 左Controlキーには影響しない。
  #
  # 有効化はKarabiner-Elements側のPreferences → Complex Modifications → Add ruleで
  # 初回だけ手動で行う(他のComplex Modificationsルールと同様、この「どのルールが
  # 有効か」という状態自体はNixでは管理しない)。
  home.file.".config/karabiner/assets/complex_modifications/external-keyboard-leftcontrol-to-fn.json".text = ''
    {
      "title": "外付けキーボード限定: 物理左Controlキーをfnキーにする",
      "rules": [
        {
          "description": "外付けキーボード(vendor_id 1241 / product_id 323)でのみ、物理左Controlキーをfn(Globe)キーとして送出する",
          "manipulators": [
            {
              "type": "basic",
              "from": {
                "key_code": "left_control",
                "modifiers": { "optional": ["any"] }
              },
              "to": [{ "key_code": "fn" }],
              "conditions": [
                {
                  "type": "device_if",
                  "identifiers": [
                    { "vendor_id": 1241, "product_id": 323 }
                  ]
                }
              ]
            }
          ]
        }
      ]
    }
  '';

  # Karabiner-Elements: 外付けキーボード(vendor_id 1241 / product_id 323)専用に、
  # 左Commandキーと左Optionキーを入れ替える。
  #
  # 背景: このキーボードはWindows配列で、スペースキーの左隣が物理的にAlt(Option)、
  # その外側がWin(Command)という並びになっている。Mac配列(スペースの左隣がCommand)と
  # 逆のため、左Command⇔左Optionを入れ替えてMac配列と同じ指使いで打てるようにする。
  #
  # 元々はKarabiner-Elements GUIのSimple Modifications(Devices → 対象キーボード)で
  # 設定していたものを、他のルールと同様にNixで管理できるようComplex Modificationsへ
  # 移行したもの。
  #
  # 注意: Simple Modifications側の「left_command→left_option」「left_option→left_command」
  # の2エントリを残したままこのルールを有効化すると二重に変換されて元に戻ってしまうため、
  # Karabiner-Elements Preferences → Simple Modifications → 対象キーボードを選択し、
  # 該当2エントリを削除すること。
  #
  # 有効化はKarabiner-Elements側のPreferences → Complex Modifications → Add ruleで
  # 初回だけ手動で行う(他のComplex Modificationsルールと同様、この「どのルールが
  # 有効か」という状態自体はNixでは管理しない)。
  home.file.".config/karabiner/assets/complex_modifications/external-keyboard-swap-command-option.json".text = ''
    {
      "title": "外付けキーボード限定: 左Commandキーと左Optionキーを入れ替える",
      "rules": [
        {
          "description": "外付けキーボード(vendor_id 1241 / product_id 323)でのみ、左Commandキーと左Optionキーを入れ替える",
          "manipulators": [
            {
              "type": "basic",
              "from": {
                "key_code": "left_command",
                "modifiers": { "optional": ["any"] }
              },
              "to": [{ "key_code": "left_option" }],
              "conditions": [
                {
                  "type": "device_if",
                  "identifiers": [
                    { "vendor_id": 1241, "product_id": 323 }
                  ]
                }
              ]
            },
            {
              "type": "basic",
              "from": {
                "key_code": "left_option",
                "modifiers": { "optional": ["any"] }
              },
              "to": [{ "key_code": "left_command" }],
              "conditions": [
                {
                  "type": "device_if",
                  "identifiers": [
                    { "vendor_id": 1241, "product_id": 323 }
                  ]
                }
              ]
            }
          ]
        }
      ]
    }
  '';

  # Karabiner-Elements: Emacs風のCtrl+f/b/n/pでカーソルを右/左/下/上に移動できる
  # ようにする(GUIアプリ全般向け)。ターミナルアプリ(Terminal.app/iTerm2/Ghostty)は
  # bundle_identifierで除外している。これらの内部ではvimのCtrl+f/b(1画面
  # スクロール)やless/manのページング等、Ctrl+f/b/n/pに矢印移動とは別の意味が
  # 既に割り当たっているため、ここで単純な矢印キーに変換すると壊れてしまうため。
  #
  # mandatory: ["control"]は左右どちらのControlキーにもマッチする。fromで
  # 消費したControl修飾はデフォルトでtoには引き継がれない(=Ctrl+Rightのような
  # ワード送りではなく、素の矢印キー1つ分の移動として送出される)。
  #
  # 有効化はKarabiner-Elements側のPreferences → Complex Modifications → Add ruleで
  # 初回だけ手動で行う(他のComplex Modificationsルールと同様、この「どのルールが
  # 有効か」という状態自体はNixでは管理しない)。
  home.file.".config/karabiner/assets/complex_modifications/ctrl-fbnp-cursor-move.json".text = ''
    {
      "title": "Ctrl+f/b/n/pでカーソル移動する(ターミナルアプリを除く)",
      "rules": [
        {
          "description": "Ctrl+f/b/n/pを右/左/下/上矢印キーに変換する。Terminal.app/iTerm2/Ghosttyでは無効(vim等のCtrl+f/b/n/pをそのまま使うため)",
          "manipulators": [
            {
              "type": "basic",
              "from": {
                "key_code": "f",
                "modifiers": { "mandatory": ["control"], "optional": ["any"] }
              },
              "to": [{ "key_code": "right_arrow" }],
              "conditions": [
                {
                  "type": "frontmost_application_unless",
                  "bundle_identifiers": [
                    "^com\\.apple\\.Terminal$",
                    "^com\\.googlecode\\.iterm2$",
                    "^com\\.mitchellh\\.ghostty$"
                  ]
                }
              ]
            },
            {
              "type": "basic",
              "from": {
                "key_code": "b",
                "modifiers": { "mandatory": ["control"], "optional": ["any"] }
              },
              "to": [{ "key_code": "left_arrow" }],
              "conditions": [
                {
                  "type": "frontmost_application_unless",
                  "bundle_identifiers": [
                    "^com\\.apple\\.Terminal$",
                    "^com\\.googlecode\\.iterm2$",
                    "^com\\.mitchellh\\.ghostty$"
                  ]
                }
              ]
            },
            {
              "type": "basic",
              "from": {
                "key_code": "n",
                "modifiers": { "mandatory": ["control"], "optional": ["any"] }
              },
              "to": [{ "key_code": "down_arrow" }],
              "conditions": [
                {
                  "type": "frontmost_application_unless",
                  "bundle_identifiers": [
                    "^com\\.apple\\.Terminal$",
                    "^com\\.googlecode\\.iterm2$",
                    "^com\\.mitchellh\\.ghostty$"
                  ]
                }
              ]
            },
            {
              "type": "basic",
              "from": {
                "key_code": "p",
                "modifiers": { "mandatory": ["control"], "optional": ["any"] }
              },
              "to": [{ "key_code": "up_arrow" }],
              "conditions": [
                {
                  "type": "frontmost_application_unless",
                  "bundle_identifiers": [
                    "^com\\.apple\\.Terminal$",
                    "^com\\.googlecode\\.iterm2$",
                    "^com\\.mitchellh\\.ghostty$"
                  ]
                }
              ]
            }
          ]
        }
      ]
    }
  '';

  home.file.".zshrc".text = ''
    # macOSがjq等一部のCLIツールを/usr/bin配下に同梱するようになっており、
    # path_helper(/etc/zprofile)が組み立てるPATHでは/usr/binがNixの
    # ~/.nix-profile/binより前に来てしまう(Nixでインストールした同名コマンドが
    # 見えない)。ここで明示的に先頭へ持ってきて、Nix版を優先させる。
    export PATH="$HOME/.nix-profile/bin:/nix/var/nix/profiles/default/bin:$PATH"

    # 上のPATH変更でmanもNix版(man-db)になる。/usr/bin/manはシェルスクリプトの
    # ラッパーでxcrun経由でXcode CLTのmanディレクトリを見に行くが、man-dbはそれを
    # しないため`man git`等280ページが引けなくなる。MANPATHに足して補う。
    # 先頭のコロンは「man-dbのデフォルトmanpathを維持したうえで追加する」意味。
    export MANPATH=":/Library/Developer/CommandLineTools/usr/share/man"

    eval "$(/opt/homebrew/bin/brew shellenv zsh)"
    eval "$(direnv hook zsh)"
    eval "$(fzf --zsh)"
    eval "$(zoxide init zsh)"

    alias ll='eza -la --git'
    alias emacs='emacs -nw'

    # uv
    export PATH="$HOME/.local/bin:$PATH"

    # rust-study: cargo/rustcをNixビルドのコンテナ(Rustツールチェーンのみ)内で実行する。
    # 編集(Emacs/eglot/補完)はローカルのrustup/rust-analyzerで行い、
    # ビルド・実行だけコンテナに委譲する。globalの`cargo`は上書きしない。
    # `-C <path>` でカレントディレクトリ以外のプロジェクトも指定できる
    # (cargo本家の`-C`と同じ感覚で使える。未指定時は$PWDを使う)。
    # 詳細: rust-study/notes/07-dev-environment.md
    cargo-box() {
      local project_dir="$PWD"
      if [ "$1" = "-C" ]; then
        project_dir="$(cd "$2" 2>/dev/null && pwd)"
        if [ -z "$project_dir" ]; then
          echo "cargo-box: no such directory: $2" >&2
          return 1
        fi
        shift 2
      fi
      docker run --rm -it -v "$project_dir":/workspace -w /workspace cargo-box:latest cargo "$@"
    }
  '';


  # hunk: git/AIエージェントとのレビュー用diffビューア。パッケージ本体は
  # 上のimportsで読み込んだ公式home-managerモジュール(programs.hunk)経由で
  # 導入する。
  programs.hunk = {
    enable = true;
    # 注意: enableGitIntegrationはprograms.git.settings.core.pagerを設定するだけで、
    # このリポジトリではprograms.git自体を有効化していないため実際には無効(no-op)。
    # gitのpagerとしてhunkを使う設定は `git config --global core.pager "hunk pager"` を
    # 手動実行して~/.gitconfig(home-manager管理外)に反映している。
    enableGitIntegration = true;
    enableClaudeIntegration = true; # ~/.claude/skills/hunk-reviewにレビュースキルをリンク
    settings = {
      theme = "catppuccin-mocha"; # Ghostty/Emacs/batと合わせてCatppuccin Mochaに統一
    };
  };

  # bat: Ghostty/Emacs/hunkと同じCatppuccin Mochaに揃える。batは
  # Catppuccin系テーマを標準でバンドルしているため、名前を指定するだけでよい。
  #
  # テーマ指定にはもう一つ理由があり、themeを明示しない場合batは背景が
  # ダーク/ライトどちらかを自動判定するためOSC 11(背景色問い合わせ)を
  # 端末に送る。端末によってはこの問い合わせへの応答をbatが読み取る前に
  # 画面へそのまま描画してしまい、標準出力にエスケープ応答の文字列が
  # 混ざって表示されることがある。テーマを固定するとこの問い合わせ自体が
  # 発生しなくなり、この文字化けも同時に回避できる。
  programs.bat = {
    enable = true;
    config = {
      theme = "Catppuccin Mocha";
    };
  };

  programs.emacs = {
    enable = true;
    # withMailutils = falseで、Emacs本体が依存するmailutils(movemail等メール機能用の
    # ライブラリ)をビルド対象から外している。メール機能は使っておらず、また現在の
    # nixpkgs rolling channelではmailutils-3.21がaarch64-darwinでリンクエラーにより
    # ビルドできない状態(libmu_sieve内でシンボル未解決)のため、無効化して回避する。
    # nixpkgs側で修正されたら、この行は不要になるかもしれない。
    package = pkgs.emacs.override { withMailutils = false; };
    extraPackages = epkgs: [
      epkgs.nix-mode
      epkgs.markdown-mode
      epkgs.rust-mode
      epkgs.go-mode
      epkgs.typescript-mode
      epkgs.php-mode
      epkgs.catppuccin-theme # cmuxで使っているテーマ、Catppuccin Mochaに合わせる
      epkgs.corfu           # 補完ポップアップUI
      epkgs.orderless       # あいまい一致の補完スタイル
      epkgs.cape            # 補完ソース追加(ファイルパス等)
    ];
  };

  home.file.".emacs.d/early-init.el".text = ''
    ;;; -*- lexical-binding: t; -*-
    ;; 一部の端末で、起動時のDA/背景色問い合わせへの応答が
    ;; ファイルバッファの先頭に誤挿入される問題を回避するため、
    ;; ターミナル機能の自動検出（エスケープシーケンス問い合わせ）を無効化する
    (setq xterm-extra-capabilities nil)
  '';

  # rustup(home.packagesで管理)配下のrustc/cargo/rust-analyzer等の実体
  # (~/.rustup)はNix管理外のため、新しいMacでは`rustup component add`を
  # 手動実行しないとrust-analyzerが入らずEmacsのeglotが動かない
  # (「Unknown binary 'rust-analyzer' in official toolchain」で失敗する)。
  # switchのたびに自動実行して踏み忘れを防ぐ。ネットワーク不通/社内プロキシ下
  # でもswitch全体を失敗させたくないため || true で握りつぶす(その場合は
  # rust-analyzerが入らないまま気付かない可能性があるが、Rustは主目的では
  # ないため許容する)。ツールチェーン本体(`rustup toolchain install`)は
  # 新品Macで1.4Gのダウンロードがぶら下がるため、あえて含めない。
  home.activation.rustComponents = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD ${pkgs.rustup}/bin/rustup component add rust-analyzer rust-src || true
  '';

  # Orcaアプリ(https://www.onorca.dev/, bundle id: com.stablyai.orca)の
  # 一部設定をdotfilesでPC間共有する。
  #
  # Orca本体はディスクイメージ(dmg)からインストールしたアプリであり、Homebrew/Nixでは
  # 管理していない(このhome.nixが管理するのは後述の設定ファイルのみ)。
  # なお、Homebrewには同名の`orca`(cask)が存在するが、これはPlotlyのグラフを画像化する
  # 別プロジェクト(plotly/orca)であり、このOrcaアプリとは無関係の別物なので注意。
  #
  # orca-data.jsonはOrcaのアプリ状態全体のダンプ(repos/sshTargets/telemetry.installId等の
  # マシン・セッション固有データを含む)であり、home.fileでファイル全体を管理すると
  # /nix/storeへの読み取り専用シンボリックリンクになりOrcaが書き込めなくなる。
  # そのためjqでsettings以下の特定キーだけを既存ファイルにマージする。
  # Orca起動中は次回のアプリ内変更で上書きされる可能性があるため、
  # `home-manager switch`前にOrcaを終了しておくこと。
  home.activation.orcaSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    orcaDataFile="$HOME/Library/Application Support/orca/profiles/local-default/orca-data.json"
    if [ -f "$orcaDataFile" ]; then
      $DRY_RUN_CMD ${pkgs.jq}/bin/jq \
        --arg workspaceDir "$HOME/dev/orca" \
        --arg theme "dark" \
        --arg soundId "ding" \
        '.settings.workspaceDir = $workspaceDir
          | .settings.theme = $theme
          | .settings.notifications.customSoundId = $soundId' \
        "$orcaDataFile" > "$orcaDataFile.tmp" \
        && $DRY_RUN_CMD mv "$orcaDataFile.tmp" "$orcaDataFile"
    fi
  '';

  # Rex(Homebrew cask `rex-app`)の設定。~/.config/rex/init.lua を管理する。
  xdg.configFile."rex/init.lua".text = ''
    rex.bind("cmd+c", "pane.copy")

    -- Visual Studio Codeに寄せて、Ctrl+`で画面下部に、高さ25%のターミナルを開く。
    -- (VS Codeのようなトグルではなく、押すたびに新しいペインを追加する)
    -- どのペインにフォーカスがあっても、同じタブの「一番初めからあるターミナル」の下に開く。
    -- frexのツリー(Files)とビューア(Viewer)は除き、残りのターミナルのうち
    -- IDが最小(=最も古い。IDは時刻順)のものを選ぶ。見つからなければフォーカス中のペインの下に開く。
    -- pane.splitは割合を指定できず常に50%になる。session.new_splitのratioも効かない。
    -- 分割した直後にsession.resize_paneで境界を動かしても、あとからRexが50%に戻してしまう
    -- (実測では、分割から0.1秒以上あけてから動かすと25%のまま残る)。
    -- 設定ファイルのアクションではrex.sleepが使えないため、/bin/sleepをrex.execで
    -- 呼んで待っている(待っている間もRexはキー入力を処理できる)。
    -- 新しいターミナルは、基準にしたペインのフォアグラウンドプロセスの作業ディレクトリで開く。
    rex.action{
      name  = "terminal_bottom",
      title = "Open Terminal at Bottom (25%)",
      run   = function(ctx, args)
        local terminal = "com.superlogical.terminal"
        local shell = terminal .. ".shell"

        -- viewの中から、ブロック(block_idとflavorを持つ表)を再帰的に集める
        local function collect(node, out)
          if type(node) ~= "table" then return end
          if node.block_id and node.flavor then out[#out + 1] = node end
          for _, v in pairs(node) do collect(v, out) end
        end

        -- フォーカス中のペインがあるタブの、一番古いターミナルを探す
        local anchor = ctx.block_id
        local view = rex.session.view{}
        if view and view.windows then
          for _, w in ipairs(view.windows) do
            local blocks = {}
            collect(w, blocks)
            local inWindow = false
            for _, b in ipairs(blocks) do
              if b.block_id == ctx.block_id then inWindow = true end
            end
            if inWindow then
              local ids = {}
              for _, b in ipairs(blocks) do
                if b.flavor == shell and b.label ~= "Files" and b.label ~= "Viewer" then
                  ids[#ids + 1] = b.block_id
                end
              end
              table.sort(ids)
              if ids[1] then anchor = ids[1] end
            end
          end
        end

        local cwd
        local proc = rex.block.call(terminal, "process", { block_id = anchor })
        if proc and proc.foreground and proc.foreground.cwd then
          cwd = proc.foreground.cwd
        end

        local split, err = rex.session.new_split{
          anchor_id = anchor,
          direction = "vertical",
          side      = "after",
          focus     = true,
          layout    = rex.layout.block{
            flavor  = shell,
            options = cwd and { cwd = cwd } or nil,
          },
        }
        if err ~= nil then error(err, 0) end

        rex.exec({ "/bin/sleep", "0.3" })

        local _, rerr = rex.session.resize_pane{
          direction       = "vertical",
          before_block_id = anchor,
          after_block_id  = split.block_ids[1],
          ratio           = 0.75,
        }
        if rerr ~= nil then error(rerr, 0) end
      end,
    }
    rex.bind("ctrl+`", "terminal_bottom")

    -- frex: Cmd+B でプロジェクトのファイルツリー/ビューアを同じタブの左に開く。
    -- (frexの既定はCmd+Shift+E。Visual Studio Codeのサイドバー開閉に合わせて変更)
    -- 本体とPygments入りPythonはNixストアのもの(let節のfrexSrc/frexPython)。
    -- ビューアでEを押すとEmacs(ターミナル版)で開く(let節のfrexLauncherが$VISUALを設定)。
    require("frex").setup{
      key = "cmd+b",
      external_editor = true, -- e/Enter(ビューア)とツリーのe/Enterで、内蔵エディタでなく$VISUAL(Emacs)を開く
      python = "${frexLauncher}",
    }
  '';

  # frexのキー設定。ツリーでEnterを押すと、ビューアで表示するのではなく、そのファイルを
  # Emacs(ターミナル版)で開く(external_editor = trueと組み合わせる)。
  # 値を書いたアクションの既定キーは置き換わり、他のアクションが持っていた同じキーは外れる。
  # ここではEnterが`open`(ビューアで表示)から`edit`に移る。フォルダの開閉は→/←(l/h)を使う。
  # ビューアで表示するだけなら、o/Spaceを使う。
  xdg.configFile."frex/keys.conf".text = ''
    [tree]
    edit = e enter
  '';

  # frex.lua: frex本体(Nixストア)を指すローダー。install.shが生成するものと同じ形で、
  # init.luaをNixで管理しているためinstall.shを使わずここで管理する。
  xdg.configFile."rex/frex.lua".text = ''
    local root = "${frexRoot}"
    local frex = dofile(root .. "/lua/frex.lua")
    frex.root = root
    return frex
  '';

  home.file.".emacs.d/init.el".text = ''
    ;;; -*- lexical-binding: t; -*-
    ;; C-h を Backspace に変更
    (global-set-key (kbd "C-h") 'delete-backward-char)

    ;; rust-study のように、トップレベルにworkspace用Cargo.tomlを置かず
    ;; 独立した複数crateがサブディレクトリに散らばっているリポジトリでは、
    ;; project.elのデフォルト(VCルート=.gitのある場所)のままだとeglotが
    ;; リポジトリ全体を1プロジェクトとして扱ってしまい、rust-analyzerが
    ;; 一部のcrate(Cargo.toml)しか検出しないことがある。
    ;; Cargo.tomlがあるディレクトリ自体をプロジェクト境界として認識させ、
    ;; crateごとに正しくスコープされたrust-analyzerが起動するようにする。
    (setq project-vc-extra-root-markers '("Cargo.toml"))
  
    ;; Catppuccin Mocha テーマ
    ;; Nix(home-manager)でインストールしたパッケージはload-pathには追加されるが、
    ;; custom-theme-load-pathには追加されない(package.elの通常のアクティベーション
    ;; を経由しないため)。load-themeはcustom-theme-load-pathしか見ないため、
    ;; いきなりload-themeを呼ぶと"Unable to find theme file"エラーで停止し、
    ;; それ以降のinit.el全体(markdown-mode等の設定含む)が読み込まれなくなる。
    ;; 先にrequireしてファイルを読み込ませることで、catppuccin-theme.el内の
    ;; custom-theme-load-pathへの自己登録処理を先に走らせてから解決する。
    (require 'catppuccin-theme)
    (setq catppuccin-flavor 'mocha)
    (load-theme 'catppuccin :no-confirm)
    (catppuccin-reload)
  
    ;; フォント（JetBrains Mono はcmuxと同じ）
    (set-face-attribute 'default nil
                        :family "JetBrainsMono Nerd Font"
                        :height 140)

    ;; Rust: rust-mode + eglot(Emacs29+標準LSPクライアント)
    ;; rustup でインストールした rust-analyzer にPATHが通っていれば
    ;; eglot が自動で認識するため追加設定は不要。
    (require 'rust-mode)
    (add-to-list 'auto-mode-alist '("\\.rs\\'" . rust-mode))
    (add-hook 'rust-mode-hook 'eglot-ensure)
    (setq rust-format-on-save t)

    ;; Go: go-mode + eglot(Emacs29+標準LSPクライアント)
    ;; NixでインストールしたgoplsにPATHが通っていれば
    ;; eglot が自動で認識するため追加設定は不要。
    (require 'go-mode)
    (add-hook 'go-mode-hook 'eglot-ensure)
    (add-hook 'before-save-hook 'gofmt-before-save)

    ;; TypeScript: typescript-mode + eglot(Emacs29+標準LSPクライアント)
    ;; Nixでインストールしたtypescriptパッケージのtsserverを、typescript-language-server
    ;; がLSPプロトコルに変換してeglotに渡す。両方PATHが通っていれば追加設定は不要。
    (require 'typescript-mode)
    (add-hook 'typescript-mode-hook 'eglot-ensure)

    ;; PHP: php-mode + eglot(Emacs29+標準LSPクライアント)
    ;; NixでインストールしたphpactorにPATHが通っていれば
    ;; eglot が自動で認識するため追加設定は不要。
    (require 'php-mode)
    (add-hook 'php-mode-hook 'eglot-ensure)

    ;; interfaceのメソッド呼び出しからM-.すると宣言(interface側)にしか飛べないため、
    ;; 具体的な実装(struct側)に飛びたいときはこちらを使う。
    ;; 端末上ではC-iはTabと同じバイト(0x09)を送るため、実質C-c TABと同じキー
    ;; として扱われる点に注意。
    (global-set-key (kbd "C-c C-i") 'eglot-find-implementation)

    ;; M-. / M-, はOption+記号キーの同時押しになるため、ターミナル経由では
    ;; 伝わらないことがある。C-c C-iと同じ理由で、Ctrlベースの確実に伝わる
    ;; キーにも同じコマンドを割り当てておく。
    (global-set-key (kbd "C-c .") 'xref-find-definitions)
    (global-set-key (kbd "C-c ,") 'xref-go-back)

    ;; Markdown: 開いた時点でマークアップ記号(**, # など)を隠して表示する。
    ;; 記号を確認・編集したいときはC-c C-x C-m(markdown-toggle-markup-hiding)
    ;; で一時的に表示/非表示を切り替えられる。
    ;; markdown-hide-markupはmarkdown-mode側でmake-variable-buffer-local指定
    ;; されているため、単純にsetqすると起動時にカレントだったバッファ(*scratch*等)
    ;; にしかローカル設定されず、実際に開くMarkdownバッファには反映されない。
    ;; 全バッファのデフォルト値を変えるにはsetq-defaultを使う必要がある。
    (require 'markdown-mode)
    (setq-default markdown-hide-markup t)

    ;; 補完UI: corfu(ポップアップ) + orderless(あいまい一致) + cape(補完ソース追加)
    (require 'orderless)
    (setq completion-styles '(orderless basic)
          completion-category-defaults nil
          completion-category-overrides '((file (styles partial-completion))))

    (require 'corfu)
    (global-corfu-mode)
    (setq corfu-auto t
          corfu-auto-delay 0.1
          corfu-auto-prefix 1)

    ;; Emacs 31以降はターミナルでも子フレーム(ポップアップ)がネイティブに
    ;; 描画できるようになったため、corfu-terminalパッケージ自体が不要になった
    ;; (読み込むと"corfu-terminal is not needed on Emacs 31"と警告が出る)。

    (require 'cape)
    (add-to-list 'completion-at-point-functions #'cape-file)
  '';

  # Home Manager is pretty good at managing dotfiles. The primary way to manage
  # plain files is through 'home.file'.
  home.file = {
    # # Building this configuration will create a copy of 'dotfiles/screenrc' in
    # # the Nix store. Activating the configuration will then make '~/.screenrc' a
    # # symlink to the Nix store copy.
    # ".screenrc".source = dotfiles/screenrc;

    # # You can also set the file content immediately.
    # ".gradle/gradle.properties".text = ''
    #   org.gradle.console=verbose
    #   org.gradle.daemon.idletimeout=3600000
    # '';

    # Ghostty: これまで~/.config/ghosttyを手動編集で管理していたが、
    # home.nixに移して他の設定と同様にNixで管理する。theme指定は
    # Emacsと揃えたCatppuccin Mocha。background/foreground/cursor-color
    # は手動運用時代からの上書きで、テーマ既定のbase(#1e1e2e)より一段暗い
    # crust(#11111b)を使う好みを引き継いでいる。
    ".config/ghostty/config".text = ''
      # フォント
      font-family = "JetBrains Mono"
      font-size = 16
      adjust-cell-height = 10%

      # テーマ(Catppuccin Mocha。背景色のみcrustトーンに独自上書き)
      theme = "Catppuccin Mocha"
      background = #11111b
      foreground = #cdd6f4
      cursor-color = #f5e0dc

      # 背景透過・ブラー
      background-opacity = 0.90
      background-blur-radius = 20

      # ウィンドウ
      window-padding-x = 10
      window-padding-y = 10
      window-padding-balance = true
      macos-titlebar-style = transparent
      macos-window-shadow = true
      mouse-hide-while-typing = true

      # 分割ペイン
      unfocused-split-opacity = 0.80
      unfocused-split-fill = #11111b
      split-divider-color = #45475a

      # スクロールバック
      scrollback-limit = 50000

      # 作業ディレクトリ
      working-directory = ~/code

      # metaキーを左optionに割り当てる
      macos-option-as-alt = left

      # 操作性
      #
      # copy-on-select(選択と同時に自動コピー)は無効化している。Ghosttyの
      # 自動コピーは常にplainテキストとHTML(スタイル付き)を同時に
      # クリップボードへ書き込む(mixed形式)実装になっているが、HTML側は
      # 各行末の空白トリムが選択範囲の最終行にしか効かないバグがあり、
      # 途中行の行末に大量の半角スペースが残ってしまう。Emacs上のテキストを
      # マウス選択してリッチテキスト対応の入力欄(Webのチャット欄等)に
      # 貼り付けると、この余分な空白がそのまま貼り付けられる原因になっていた。
      # plain強制のコピー(下のkeybind)に一本化することで回避する。
      copy-on-select = false
      # デフォルトの"copy"アクション(右クリックメニュー等)とCmd+Cを、
      # 上記の理由からHTML付き(mixed)ではなくplainテキストのみのコピーに
      # 上書きする。選択後はCmd+Cで明示的にコピーする運用になる。
      keybind = copy=copy_to_clipboard:plain
      keybind = super+c=copy_to_clipboard:plain
      clipboard-read = allow
      clipboard-write = allow
    '';

    # direnv: 本体はBrewfileでインストール(brew "direnv")しているが、
    # 設定ファイル(~/.config/direnv/direnvrc)はこれまで手動編集で
    # 管理していたためNix管理下に移す。layout_uvはuvでの.venv作成を
    # direnvのlayoutコマンドとして使えるようにするカスタム関数。
    ".config/direnv/direnvrc".text = ''
      layout_uv() {
        if [[ -d ".venv" ]]; then
          VIRTUAL_ENV="$(pwd)/.venv"
        fi

        if [[ -z $VIRTUAL_ENV || ! -d $VIRTUAL_ENV ]]; then
          log_status "No virtual environment found. Creating one with uv..."
          uv venv .venv
          VIRTUAL_ENV="$(pwd)/.venv"
        fi

        export VIRTUAL_ENV
        export PATH="$VIRTUAL_ENV/bin:$PATH"
        log_status "Using virtualenv: $VIRTUAL_ENV"
      }
    '';
  };

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. These will be explicitly sourced when using a
  # shell provided by Home Manager. If you don't want to manage your shell
  # through Home Manager then you have to manually source 'hm-session-vars.sh'
  # located at either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  ~/.local/state/nix/profiles/profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/ty/etc/profile.d/hm-session-vars.sh
  #
  home.sessionVariables = {
    # EDITOR = "emacs";
  };

  # Ollama: ローカルLLMのランタイム。launchdエージェント(ログイン時起動・
  # クラッシュ時再起動)として常駐させる。ollama本体もこのモジュールが
  # home.packagesに追加するため、home.packages側には書かない。
  # Metal GPUを使うためDockerの外(Mac側)で動かし、devcontainerからは
  # host.docker.internal:11434で接続する。待ち受けはデフォルトの
  # 127.0.0.1:11434のまま(LANには公開しない)。
  services.ollama.enable = true;

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
