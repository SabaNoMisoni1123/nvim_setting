# AGENTS.md

このリポジトリは Neovim の個人設定です。Windows ネイティブと WSL（Ubuntu）の両方で同じ設定を使います。回答は日本語で行ってください。

## 基本方針

- 変更前にリポジトリ内の実ファイルを確認し、既存の構成と書き方を優先する。
- Neovim 本体、Lua API、プラグイン API、設定項目について判断するときは、可能な限り Context7 MCP で最新または対象バージョンのドキュメントを確認する。
- 機能の追加や挙動の変更は、可能な限りプラグインと Neovim 本体の設定（オプション、標準コマンド、公開 API）の範囲で対応する。独自の Lua 実装や内部関数の上書きが必要な場合は、設定だけでは満たせない点を示して、ユーザーの確認を取ってから行う。
- プロジェクト固有の挙動は外部ドキュメントよりこのリポジトリ内のファイルを優先する。
- 既存の未コミット変更はユーザーの作業として扱い、明示依頼なしに戻さない。
- 不要な大規模リファクタリングやプラグインの入れ替えは避け、依頼された目的に対して最小限で一貫した変更にする。

## 対象バージョン

- Neovim: 0.12 系を基準にする（Windows 環境は v0.12.7 を確認済み）。WSL 側も 0.12 系に揃える。0.13 系は、ユーザーの指示があるまで使わない。
- 設定言語: Lua
- プラグイン管理: lazy.nvim
- LSP 設定: Neovim 0.11 以降の `vim.lsp.config()` と `vim.lsp.enable()` を前提にする。

## OS 対応

- 対象は Windows ネイティブ（`nvim.exe`）と WSL（Ubuntu）。片方だけで動く変更をしない。
- OS 判定と外部コマンドの確認は `lua/platform.lua` を使い、各ファイルに判定処理を重複させない。
- 設定ディレクトリは `vim.fn.stdpath("config")` で取得する。`~/.config/nvim` や `XDG_CONFIG_HOME` を直接使わない。
- 端末ごとに役割が違う。設定は利用しうる全言語分を持ち、各端末では外部コマンドがある機能だけを有効にする。未導入の言語の設定も削除しない。
- 外部コマンドが必須のプラグインは、`lua/plugins.lua` の spec に `cond` を付ける。一部のキーだけが依存する場合は `available_keys()` の `requires` を使う。
- LSP サーバーなどの外部ツールはユーザーが導入する。勝手にインストールしない。
- クリップボードは、WSL に `xclip` がある場合だけ明示し、それ以外は Neovim の自動検出に任せる。

## リポジトリ構成

- `lua/platform.lua`: OS 判定と外部コマンド確認。
- `init.lua`: 起動時の入口。WSL の PATH と `vim.ui.open`、クリップボード、leader、provider、各 Lua モジュールの読み込みを扱う。
- `lua/plugins.lua`: lazy.nvim の bootstrap とプラグイン定義を集約する。
- `lua/lazy_events.lua`: 初回描画の後に発火する遅延ロード用イベント（`User FilePost`、`User LazyFt_<filetype>`）。`BufReadPre` や `ft` は描画前に同期で読み込むため、急がないプラグインはこちらを使う。
- `lua/lsp.lua`: LSP 全体設定。サーバー有無を確認し、`vim.lsp.config()` / `vim.lsp.enable()` で有効化する。
- `lua/set.lua`: Neovim オプション設定。
- `lua/mapping.lua`: グローバルキーマップ。
- `lua/autocmd.lua`: autocmd。
- `lua/ftmapping.lua`: filetype 固有のキーマップ。
- `lua/blink_config.lua`: blink.cmp（v1）と LuaSnip の設定。
- `lua/blink_words.lua`: 英単語辞書（`look`）と `mocword` の補完ソース。
- `lua/edit_config.lua`: 囲み文字、テキストオブジェクト、ラベルジャンプの設定。
- `lua/open_target.lua`: `<Leader>b` の動作（URL はブラウザ、ファイルはバッファ、存在しないファイルは作成、Markdown の見出し・アンカーへの移動、それ以外は Web 検索）。
- `lua/treesitter_config.lua`: nvim-treesitter（main ブランチ）の設定。
- `lua/project_config.lua`: neovim-project（プロジェクト切り替えとセッション復元）の設定。対象フォルダは端末ごとに ホームディレクトリの `~/local_projects.lua`（リポジトリ外、両 OS 共通）に書く。
- `lua/lua_line.lua`: lualine の設定。上部はタブページごとに画面上の全ファイル名を並べる（`tabs` の `fmt`）。画面に出ていないバッファは表示しない。
- `lua/nvim_tree.lua`, `lua/pantran_config.lua`, `lua/img_clip.lua`: 各プラグイン・機能の個別設定。
- `lua/lsp/`: LSP 補助設定。
- `lua/overseer/template/`: overseer のテンプレート。
- `.claude/skills/nvim-config-check/`: 設定変更後の検証手順とスクリプト。
- `.claude/skills/nvim-maintain/`: プラグイン更新や修復などの保守手順。
- `.mcp.json`, `.codex/config.toml`: Claude Code / Codex 用の Context7 MCP 設定。
- `lazy-lock.json`: lazy.nvim のロックファイル。`.gitignore` 対象のため環境ごとに異なる。プラグイン更新依頼がない限り不用意に変更しない。

## 実装ルール

- Lua は既存スタイルに合わせ、`vim.opt`、`vim.g`、`vim.keymap.set`、`vim.api.nvim_create_autocmd` など Neovim Lua API を使う。
- 対象バージョンで非推奨の API は新規に増やさない。
  - LSP 診断は `vim.lsp.diagnostic.*` ではなく `vim.diagnostic.*` を使う。
  - 診断ジャンプは `vim.diagnostic.goto_next()` / `goto_prev()` ではなく `vim.diagnostic.jump()` を使う。
- LSP サーバー追加・変更は `lua/lsp.lua` の `enable_if_installed()` の流れに合わせ、外部コマンドが未導入でも起動エラーにしない。
- `nvim-lspconfig` を使う場合も、`require("lspconfig").SERVER.setup()` を新規追加せず、`vim.lsp.config()` / `vim.lsp.enable()` を優先する。
- プラグイン追加・変更は原則 `lua/plugins.lua` に集約し、設定が大きくなる場合だけ `lua/` 配下に専用モジュールを分ける。
- キーマップは `vim.keymap.set()` を使い、可能な限り `desc` を付ける。既存キーマップとの衝突を確認してから追加する。
- ファイルタイプ固有の設定は、グローバル設定へ混ぜず `ftmapping.lua`、autocmd、または専用モジュールに寄せる。
- OS/WSL/外部コマンド依存の処理は存在確認を入れ、未導入環境でエラーにならないようにする。

## 検証

- 設定を変更したら `.claude/skills/nvim-config-check/SKILL.md` の手順で検証する。`+qa` だけの起動では遅延ロード分を検証できない。
- 検証できるのは実行中の OS だけなので、もう一方の OS は未検証と明記する。
- LSP やプラグインの起動確認が必要な場合は、対象ファイルを指定した headless 起動や `:checkhealth` 相当の確認を行う。
- プラグイン更新や lockfile 変更を伴う場合は、変更理由と影響範囲を明記する。
- 実行できなかった検証がある場合は、その理由を回答に明記する。

## 回答スタイル

- 回答は日本語で簡潔に行う。
- 変更したファイル、主な変更点、実行した検証を最後にまとめる。
- ライブラリ/API/フレームワーク/設定項目に関する提案では、Context7 MCP で確認した内容を必要に応じて反映する。
