-- lua/lsp/efm_markdown.lua

local M = {}

function M.efm_extra_cfg()
  -- efmls-configs-nvim は efm 用の linter/formatter 定義集。
  -- ここでは textlint だけ efmls-configs を使い、
  -- markdownlint-cli2 は --format(stdin->stdout) の定義を使う。

  local platform = require("platform")
  local tools = {}

  -- textlint (lint) from efmls-configs-nvim
  local ok_textlint, textlint = pcall(require, "efmls-configs.linters.textlint")
  -- efmls-configs は node_modules とグローバルを探し、見つからなければ素のコマンド名を返す
  if ok_textlint and not vim.startswith(textlint.lintCommand, "textlint ") then
    table.insert(tools, textlint)
  end

  -- markdownlint-cli2: 整形（--format: 標準入力 -> 標準出力）と診断
  if platform.executable("markdownlint-cli2") then
    local command = "markdownlint-cli2"
    -- 個人用のルールは、ファイルがある端末だけで指定する（指定先がないとコマンドが失敗する）。
    -- cmd.exe は ~ を展開しないため、ここで絶対パスにする
    local config = vim.fs.normalize("~/.markdownlint-cli2.jsonc")
    if vim.uv.fs_stat(config) then
      -- Windows の efm は cmd /c で実行し、引用符が引数にそのまま残るため囲まない。
      -- そのためホームのパスに空白がある端末では指定できない
      if not platform.is_windows then
        command = command .. " --config " .. vim.fn.shellescape(config)
      elseif not config:find(" ", 1, true) then
        command = command .. " --config " .. config
      else
        vim.notify("パスに空白があるため " .. config .. " を指定できません", vim.log.levels.WARN)
      end
    end

    table.insert(tools, {
      formatCommand = command .. " --format",
      formatStdin = true,
    })
    table.insert(tools, {
      lintCommand = command .. " -",
      lintStdin = true,
      lintIgnoreExitCode = true,
      lintFormats = { "%f:%l %m", "%f:%l:%c %m" },
    })
  end

  -- textlint fix を formatter として併用するならここに formatCommand を追加
  -- （ただし format が複数になるため運用設計が要る）

  return {
    init_options = { documentFormatting = true },
    filetypes = { "markdown" },
    settings = {
      rootMarkers = { ".git/" },
      languages = {
        markdown = tools,
      },
    },
  }
end

return M
