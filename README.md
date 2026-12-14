## 🚀 はじめに

開発環境を構築・管理するための dotfiles リポジトリです。

### ⌨️ 主な管理対象

- **Editor**: Neovim (Nightly)
- **Terminal**: WezTerm
- **Shell**: Zsh (Sheldon でプラグイン管理)
- **Multiplexer**: tmux
- **Package Manager**: Homebrew / proto
- **Others**: Karabiner-Elements, git, skk, ...

### 1. リポジトリのクローン

```bash
git clone git@github.com:noganogami/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

### 2. 初回インストール

`install.sh` を実行します。このスクリプトは以下の処理を行います。
- Homebrew のインストール（未インストールの場合）
- `just` コマンドのインストール
- **ツールのインストールと設定の反映** (`just sync` を実行し、Brewfile等のツールインストールとシンボリックリンク作成をまとめて行います)

```bash
./install.sh
```

## 🛠 日常の管理 (just)

セットアップ後は、`just` を使用して環境を最新の状態に保ちます。

| コマンド | 内容 |
| :--- | :--- |
| `just sync` | **推奨**: 設定ファイルのリンク(`link`)とツール一式のリフレッシュ(`update all`)を両方行います。 |
| `just update` | `Brewfile` のパッケージ、`proto` ツール、Neovim Nightly を更新します。(`just update all` と同等) |
| `just link` | 設定ファイル（`config/*`, `tmux.conf` 等）を `~/.config` 等にリンクのみ行います。 |
| `just update <name>` | 指定したツールを更新（またはインストール）します。 |
| `just install-tools` | `Brewfile` と `proto` に記載されたツールをインストールします。 |
| `just tangle` | `org/` の下の org ファイルから設定ファイルを書き出します。設定ファイルが直接書き換えられていれば、差分を表示して止まります。 |
| `just tangle-force` | 設定ファイルへの直接の書き換えを捨てて、`org/` の下の org ファイルから書き出します。 |
| `just check` | `org/` の下の org ファイルから書き出す内容と現在の設定ファイルの差分を表示します（書き換えはしません）。 |

## 📝 org から書き出す設定ファイル

Neovim・git・ターミナル・シェル・パッケージなど、手で書く設定ファイルの多くは `org/` の下の org ファイルのソースブロックが元です。
これらのファイルは直接編集せず、org を編集して `just tangle` を実行します。どのファイルが対象かは [org/README.org](org/README.org) にあります。

## 📁 構成

- **`config/`**: 各ツールの設定ディレクトリ。`~/.config/` 以下に動的にシンボリックリンクが張られます。
  - `nvim`, `wezterm`, `git`, `sheldon`, `alacritty`, `karabiner`
- **`org/`**: 設定ファイルの元になる org ファイル。git と Neovim はディレクトリ（`org/git/`, `org/nvim/`）に分けています。
- **`bin/`**: 自作のコマンド。`~/.local/bin` にリンクされます。
- **`scripts/`**: 管理用の補助スクリプト。
  - `link_configs.sh`: 設定ファイルのリンク処理。
  - `install_nvim_nightly.sh`: OS と CPU アーキテクチャに応じた Neovim Nightly のインストール。
  - `tangle.lua`: org ファイルから設定ファイルを書き出す処理。
  - `tangle-init.lua`: 書き出しのときに nvim を起動するための最小の設定。
- **`justfile`**: コマンドランナー。日常的なタスクを定義。
- **`Brewfile`**: Homebrew で管理するパッケージ一覧。
- **`prototools`**: [proto](https://moonrepo.dev/proto) で管理するランタイム設定。
- **`skk/`**: SKK 辞書ファイル。
