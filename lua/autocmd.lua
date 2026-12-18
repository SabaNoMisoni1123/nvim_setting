-- lua/autocmd.lua
-- markdown
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("markdown_formatoptions", { clear = true }),
  pattern = "markdown",
  callback = function()
    vim.opt_local.formatoptions:append("r")
  end,
})

-- fold: パーサーと folds クエリがある言語だけ Tree-sitter fold にする（関数、Markdown の見出しなど）。
-- ない言語は set.lua の foldmethod=indent のまま。nvim-treesitter の有無とは独立（Markdown は Neovim 同梱）。
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("treesitter_fold", { clear = true }),
  callback = function(args)
    -- tex は vimtex の fold に任せる
    if args.buf ~= vim.api.nvim_get_current_buf() or vim.tbl_contains({ "tex", "latex", "plaintex" }, args.match) then
      return
    end
    local lang = vim.treesitter.language.get_lang(args.match)
    if lang and vim.treesitter.language.add(lang) and vim.treesitter.query.get(lang, "folds") then
      vim.wo[0][0].foldmethod = "expr"
      vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
    end
  end,
})
