local M = {}

function M.setup()
  -- lazy.nvim の BufReadPre / ft は初回描画前に同期で読み込む。
  -- ft は FileType も再発火するため、描画後の独自イベントで一度だけ読み込む。
  local group = vim.api.nvim_create_augroup("lazy_events", { clear = true })
  local pending = {}
  local seen = {}

  local function fire(pattern)
    vim.schedule(function()
      vim.api.nvim_exec_autocmds("User", { pattern = pattern, modeline = false })
    end)
  end

  local function queue(pattern)
    if seen[pattern] then
      return
    end
    seen[pattern] = true
    if vim.v.vim_did_enter == 0 then
      pending[pattern] = true
    else
      fire(pattern)
    end
  end

  vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    once = true,
    callback = function()
      for pattern in pairs(pending) do
        fire(pattern)
      end
    end,
  })

  vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
    group = group,
    callback = function(args)
      if vim.bo[args.buf].buftype == "" and vim.api.nvim_buf_get_name(args.buf) ~= "" then
        queue("FilePost")
        return true
      end
    end,
  })

  local filetypes = { html = true, markdown = true, vue = true }
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    callback = function(args)
      local filetype = vim.bo[args.buf].filetype
      if filetypes[filetype] then
        queue("LazyFt_" .. filetype)
      end
    end,
  })
end

return M
