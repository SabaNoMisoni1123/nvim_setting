-- lua/lsp/efm_markdown.lua

local M = {}

function M.efm_extra_cfg()
  -- efmls-configs-nvim は「efm 用の linter/formatter 定義集」:contentReference[oaicite:3]{index=3}
  -- ここでは textlint だけ efmls-configs を使い、
  -- markdownlint-cli2 は公式の --format(stdin->stdout) を使う“確実な定義”で手書きします。:contentReference[oaicite:4]{index=4}

  local platform = require("platform")
  local tools = {}

  -- textlint (lint) from efmls-configs-nvim
  local ok_textlint, textlint = pcall(require, "efmls-configs.linters.textlint")
  -- efmls-configs は node_modules とグローバルを探し、見つからなければ素のコマンド名を返す
  if ok_textlint and not vim.startswith(textlint.lintCommand, "textlint ") then
    table.insert(tools, textlint)
  end

  -- markdownlint-cli2 (format): stdin->stdout formatting supported by --format :contentReference[oaicite:5]{index=5}
  if platform.executable("npx") then
    -- cmd.exe は ~ を展開しないため、ここで絶対パスにする
    local config = '"' .. vim.fs.normalize("~/.markdownlint-cli2.jsonc") .. '"'
    table.insert(tools, {
      formatCommand = "npx --yes markdownlint-cli2 --format --config " .. config,
      formatStdin = true,
    })

    -- markdownlint-cli2 (lint) も efm 経由で欲しい場合（任意）
    table.insert(tools, {
      lintCommand = "npx --yes markdownlint-cli2 --config " .. config .. " ${INPUT}",
      lintIgnoreExitCode = true,
      lintFormats = { "%f:%l %m", "%f:%l:%c %m" },
    })
  end

  -- textlint fix を formatter として併用するならここに formatCommand を追加
  -- （ただし format が複数になるため運用設計が要る）

  return {
    init_options = { documentFormatting = true },
    filetype = { "markdown" },
    settings = {
      rootMarkers = { ".git/" },
      languages = {
        markdown = tools,
      },
    },
  }
end

return M
