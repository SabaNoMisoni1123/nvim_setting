---
name: nvim-config-check
description: この Neovim 設定を変更した後の検証手順。init.lua や lua/ 以下の編集、プラグインの追加・更新・削除、キーマップや LSP の変更をしたとき、または「起動エラーが出る」「環境を確認して」と言われたときに使う。
---

# Neovim 設定の検証

リポジトリのルートで実行する。結果は標準出力に出る。

```sh
nvim --headless -u init.lua -c "luafile .claude/skills/nvim-config-check/check.lua"
```

`check.lua` は全プラグインを強制ロードし、次を報告する。

- `FAIL`: 起動時メッセージのエラー、未導入プラグイン、ロード失敗、クリップボード読み取りの失敗。1 件でもあれば終了コード 1。
- `INFO`: OS、Neovim のバージョン、クリップボード provider、有効な LSP、使えない外部コマンド。

## 注意

- `nvim --headless -u init.lua +qa` だけでは不十分。遅延ロードされるプラグインの `config` が実行されない。
- 変更した機能そのもの（キーマップ、コマンド、オプションの実効値）は個別に確認する。`vim.fn.maparg()`、`vim.fn.exists(":Cmd")`、`vim.o.xxx` を headless で読む。
- 検証できるのは実行中の OS だけ。もう一方の OS（Windows / WSL）は未検証と報告する。
- プラグイン更新の前に `lazy-lock.json` を退避する。Git 管理外なので、退避しないと戻せない。
