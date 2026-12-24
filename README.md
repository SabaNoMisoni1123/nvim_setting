# nvim_setting

日本語での文章執筆とプログラミングを想定した、Neovim の個人設定です。Windows ネイティブと WSL（Ubuntu）の両方で同じ設定が動きます。

- Neovim 0.12 系
- Lua 設定、プラグイン管理は [lazy.nvim](https://github.com/folke/lazy.nvim)
- 補完は blink.cmp、LSP は Neovim 標準の `vim.lsp.config()` / `vim.lsp.enable()`

## 特徴

- **Windows と WSL で共用**: 同じ設定を両方で使えます。
- **外部ツールが無くても起動できる**: LSP サーバーや外部コマンドが必要なプラグインは、コマンドが見つかったときだけ有効になります。使うものだけ入れれば動きます。
- **起動が軽い**: 急がないプラグインは、初回の描画が終わってから読み込みます。
- **Markdown / LaTeX の執筆に強い**: プレビュー、画像の貼り付け、HTML / PDF / スライド（Marp）への変換、英単語補完、文章校正に対応しています。
- **プロジェクト単位で作業できる**: プロジェクトの切り替えとセッションの復元ができます。
- **Claude Code と連携できる**: `claude` コマンドがあれば、エディタ内から呼び出せます。

## 導入

Neovim 0.12 系と Git を入れ、設定ディレクトリに clone します。

Windows（PowerShell）:

```powershell
git clone https://github.com/SabaNoMisoni1123/nvim_setting.git $env:LOCALAPPDATA\nvim
```

WSL / Linux:

```sh
git clone https://github.com/SabaNoMisoni1123/nvim_setting.git ~/.config/nvim
```

`nvim` を起動すると、lazy.nvim とプラグインが自動で入ります。

### 外部ツール（任意）

必要なものだけ入れてください。入っていない機能は無効になります。

| 用途 | コマンド |
| --- | --- |
| Python | `pyright-langserver` |
| TypeScript / Vue | `vtsls` または `typescript-language-server`、`vue-language-server` |
| Lua | `lua-language-server` |
| C / C++ | `clangd` |
| Rust | `rust-analyzer` |
| JSON / HTML / CSS | `vscode-json-language-server`、`vscode-html-language-server`、`vscode-css-language-server` |
| LaTeX | `texlab` |
| Markdown | `marksman`、`efm-langserver`、`markdownlint-cli2`（`<Leader>lf` での整形と診断） |
| 文章校正 | `ltex-ls-plus`（なければ `ltex-ls`） |
| Vim script | `vim-language-server` |
| ビルド | `make`（telescope-fzf-native、LuaSnip の正規表現） |
| Claude Code 連携 | `claude` |
| WSL のクリップボード | `xclip` |

### プロジェクトの登録

neovim-project で切り替える対象は、ホームディレクトリの `~/local_projects.lua` に書きます。この設定には含まれないので、端末ごとに用意してください。

```lua
return {
  "~/work/*",
  "~/memo",
}
```

## 画面の表示

- **上部（タブ）**: タブページごとに、画面に出ているファイル名を並べます。区切りは `│`、未保存のファイルには `●` が付きます。画面に出ていないバッファは表示しません。右端はプロジェクト名です。
- **下部（ステータス行）**: 左にモード、ブランチ、差分、診断とファイルパス、右にファイルの情報とカーソル位置を出します。文字コードは UTF-8 以外、改行コードは `unix` 以外のときだけ表示します。
- **検索件数**: noice.nvim がカーソルの横に表示します。

起動時に、前回のバッファ一覧は復元しません。

## 使っているプラグイン

| 分類 | プラグイン |
| --- | --- |
| 見た目 | gruvbox.nvim、lualine.nvim、noice.nvim、nvim-scrollbar、indent-blankline.nvim |
| ファイル・検索 | nvim-tree.lua、telescope.nvim、snacks.nvim、flash.nvim |
| 補完・LSP | blink.cmp、LuaSnip、nvim-lspconfig、efmls-configs-nvim |
| 構文 | nvim-treesitter |
| 編集 | mini.ai、mini.surround、mini.pairs、vim-easy-align、jpmoveword.vim |
| Markdown・文書 | markdown-plus.nvim、markdown-preview.nvim、img-clip.nvim、vimtex |
| Git | gitsigns.nvim、diffview-plus.nvim |
| プロジェクト | neovim-project、neovim-session-manager |
| タスク・翻訳 | overseer.nvim、pantran.nvim |
| AI | claudecode.nvim |

## ディレクトリ構成

```text
init.lua              入口
lua/
  plugins.lua         プラグイン定義
  set.lua             オプション
  mapping.lua         キーマップ
  ftmapping.lua       filetype ごとのキーマップ
  autocmd.lua         autocmd
  lsp.lua             LSP
  blink_config.lua    補完
  lua_line.lua        画面上部と下部の表示
  platform.lua        OS 判定と外部コマンドの確認
  overseer/template/  タスクのテンプレート（Markdown 変換、Marp など）
snippets/             スニペット
assets/               Markdown 変換で使う CSS
```

## 謝辞

中村くんに感謝
