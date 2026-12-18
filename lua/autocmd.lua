-- lua/autocmd.lua
-- markdown
vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function()
    vim.opt_local.formatoptions:append("r")
  end,
})

-- 端末バッファ: TUI（Claude Code など）は East Asian Ambiguous 文字を 1 セル幅で描画するため、
-- ambiwidth=double のままだと罫線・アスキーアートがずれ、Backspace の消去位置もずれる。
-- ambiwidth はグローバルなので、端末バッファにいる間だけ single にし、離れたら set.lua の値に戻す。
local base_ambiwidth = vim.o.ambiwidth
local function is_terminal(buf)
  return vim.bo[buf].buftype == "terminal"
end
vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter", "TermOpen" }, {
  group = vim.api.nvim_create_augroup("terminal_ambiwidth", { clear = true }),
  desc = "端末では ambiwidth=single にする",
  callback = function(args)
    local want = is_terminal(args.buf) and "single" or base_ambiwidth
    if vim.o.ambiwidth ~= want then
      vim.o.ambiwidth = want
      vim.cmd("redraw!")
    end
  end,
})

-- tex
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "tex", "latex" },
  callback = function()
    vim.g.tex_flavor = "latex"
  end,
})
