-- lua/autocmd.lua
-- markdown
vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function()
    vim.opt_local.formatoptions:append("r")
  end,
})

-- Claude Code の端末: TUI は East Asian Ambiguous 文字を 1 セル幅で描画するため、
-- ambiwidth=double のままだと罫線・アスキーアートがずれ、Backspace の消去位置もずれる。
-- ambiwidth はグローバルなので、Claude の端末バッファにいる間だけ single にし、離れたら set.lua の値に戻す。
local base_ambiwidth = vim.o.ambiwidth
local function is_claude_terminal(buf)
  return vim.bo[buf].buftype == "terminal" and vim.api.nvim_buf_get_name(buf):find("claude", 1, true) ~= nil
end
vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter", "TermOpen" }, {
  group = vim.api.nvim_create_augroup("claude_ambiwidth", { clear = true }),
  desc = "Claude 端末では ambiwidth=single にする",
  callback = function(args)
    local want = is_claude_terminal(args.buf) and "single" or base_ambiwidth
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
