-- lua/project_config.lua
-- neovim-project の設定。
-- プロジェクトの場所は端末ごとに違うため、ホームディレクトリの ~/local_projects.lua に書く。例:
--   return { "~/workspace/*", "~/git_local/*" }

local M = {}

local function projects()
  local list = { vim.fn.stdpath("config") }
  local path = vim.fs.joinpath(vim.uv.os_homedir(), "local_projects.lua")
  if vim.fn.filereadable(path) == 1 then
    vim.list_extend(list, dofile(path))
  end
  return list
end

-- 引数なしで起動し、空の画面が表示されているときだけ復元する。
-- 標準入力（`nvim -`）や `nvim +Man!` の内容を、復元で消さないため。
local function can_restore()
  return #vim.api.nvim_list_uis() > 0
      and vim.fn.argc() == 0
      and vim.api.nvim_buf_get_name(0) == ""
      and vim.bo.buftype == ""
      and vim.fn.line2byte(vim.fn.line("$") + 1) <= 1
end

function M.setup()
  require("neovim-project").setup({
    projects = projects(),
    last_session_on_startup = false,
    dashboard_mode = not can_restore(),
    picker = {
      type = "telescope",
      -- 候補の移動直後に決定すると、閉じた preview への描画でエラーになるため使わない
      preview = { enabled = false },
    },
    session_manager_opts = {
      -- 端末を保存すると、復元時に中のコマンド（claude など）が再実行される
      autosave_ignore_buftypes = { "terminal" },
    },
  })
end

return M
