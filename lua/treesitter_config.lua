-- lua/treesitter_config.lua
-- nvim-treesitter (main ブランチ) の設定。
-- main はパーサーとクエリの導入だけを担い、ハイライトは Neovim 本体の機能で有効にする。

local M = {}

-- markdown は markdown_inline とセットで必要
local parsers = {
  "c", "cpp", "rust", "python", "bash",
  "javascript", "typescript", "tsx", "vue", "html", "css",
  "json", "yaml",
  "markdown", "markdown_inline",
}

-- vimtex の構文ハイライトを使うため対象外にする
local excluded = { tex = true, latex = true, plaintex = true }

-- Neovim 0.12 標準の an / in（構文ノード単位の選択）を、従来のキーに割り当てる
local function map_selection(bufnr)
  local function map(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, remap = true, silent = true, desc = desc })
  end
  map("n", "T", "van", "Treesitter: select node")
  map("x", "M", "an", "Treesitter: expand selection")
  map("x", "m", "in", "Treesitter: shrink selection")
end

local function start(bufnr)
  local filetype = vim.bo[bufnr].filetype
  if excluded[filetype] then
    return
  end
  local lang = vim.treesitter.language.get_lang(filetype)
  if lang and vim.treesitter.language.add(lang) and pcall(vim.treesitter.start, bufnr, lang) then
    map_selection(bufnr)
  end
end

function M.setup()
  local treesitter = require("nvim-treesitter")
  if type(treesitter.install) ~= "function" then
    vim.notify("nvim-treesitter が旧 master ブランチです。:Lazy update nvim-treesitter を実行してください", vim.log.levels.WARN)
    return
  end
  treesitter.install(parsers)

  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("treesitter_start", { clear = true }),
    callback = function(args)
      start(args.buf)
    end,
  })
end

return M
