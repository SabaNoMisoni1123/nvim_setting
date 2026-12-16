---
name: nvim-maintain
description: この Neovim 設定（Windows と WSL 共用、lazy.nvim）の保守手順。プラグインの追加・更新・置換・削除、保守状況の評価、キーマップや LSP の修正、起動の遅さの調査、壊れたプラグインの修復をするときに使う。変更後の検証は nvim-config-check を使う。
---

# Neovim 設定の保守

先に `AGENTS.md` と変更対象の実ファイルを読む。両 OS で動くことが前提条件。

## 作業の分類

- プラグインの追加・更新・置換・削除、保守状況の評価 → `references/plugins.md`
- 起動の遅さ → `references/performance.md`
- 構成、キーマップ、LSP、Treesitter → `references/config.md`

該当する資料だけを読む。

## プラグインを追加・変更する

1. `lua/plugins.lua` の関連 spec と `lazy-lock.json` を確認する。
2. 上流の README と Context7 で、現行の API と対応バージョンを確認する。
3. 実際に使うコマンド、キー、filetype、event を遅延ロードの境界にする。
4. ビルドや外部コマンドが必要なら、`lua/platform.lua` で存在確認をする。
5. nvim-config-check を実行し、変更した機能を 1 つ以上実際に動かす。

## プラグインを更新する

1. `lazy-lock.json` を退避する。Git 管理外なので、退避しないと戻せない。
2. 全件を一度に更新せず、`nvim --headless "+Lazy! update <name>" +qa` で小分けにする。
3. 破壊的変更を `:Lazy log` と上流のリリースノートで確認する。
4. 失敗したら退避したロックファイルを戻し、`:Lazy restore` を実行する。

`:Lazy sync` は更新と削除も行うため、検証目的では使わない。

## 壊れたプラグインを直す

1. `:messages`、`:Lazy log`、関連する `:checkhealth` を記録し、故障を再現する。
2. spec と固定リビジョンを確認してから、状態を変更する。
3. 影響の小さい修復から順に試す。プラグインのディレクトリ削除は最後の手段とする。

## 完了条件

変更したファイル、Neovim のバージョン、検証コマンドと結果、未検証の OS、ロックファイルの変更を報告する。終了コード 0 だけでは完了としない。

## 出典

`references/` は kriscard/kriscard-claude-plugins の `skills/dotfiles/neovim`（MIT、`LICENSE` 参照、commit f28c5c739710）をこのリポジトリ向けに改変したもの。
