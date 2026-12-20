-- lua/project_config.lua
-- neovim-project の設定。
-- プロジェクトの場所は端末ごとに違うため、ホームディレクトリの ~/local_projects.lua に書く。例:
--   return { "~/workspace/*", "~/git_local/*" }

local M = {}
local startup_project = nil
local platform = require("platform")

function M.projects()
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

function M.prepare_startup()
  startup_project = nil
  if not can_restore() then return false end

  local patterns = {}
  for _, p in ipairs(M.projects()) do
    local pattern = vim.fs.normalize(p):gsub("/+$", "")
    if platform.is_windows then pattern = pattern:lower() end
    local ok, glob = pcall(vim.glob.to_lpeg, pattern)
    if ok and glob then
      patterns[#patterns + 1] = { glob = glob, basename = vim.fs.basename(pattern) }
    end
  end

  local function find_project(path)
    local dir = vim.fs.normalize(path)
    while dir do
      local match_dir = platform.is_windows and dir:lower() or dir
      local basename = vim.fs.basename(match_dir)
      for _, pattern in ipairs(patterns) do
        if (basename:sub(1, 1) ~= "." or pattern.basename:sub(1, 1) == ".")
            and pattern.glob:match(match_dir) then
          return dir
        end
      end
      local parent = vim.fs.dirname(dir)
      if not parent or parent == dir then break end
      dir = parent
    end
  end

  local cwd = vim.uv.cwd()
  if cwd then startup_project = find_project(cwd) end
  if not startup_project and vim.env.PWD and cwd then
    local real_pwd = vim.uv.fs_realpath(vim.env.PWD)
    local real_dir = real_pwd and vim.fs.normalize(real_pwd)
    local cwd_dir = vim.fs.normalize(cwd)
    if platform.is_windows then
      if real_dir then real_dir = real_dir:lower() end
      cwd_dir = cwd_dir:lower()
    end
    if real_dir == cwd_dir then
      startup_project = find_project(vim.env.PWD)
    end
  end
  return startup_project ~= nil
end

function M.setup()
  require("neovim-project").setup({
    projects = startup_project and { startup_project } or M.projects(),
    last_session_on_startup = false,
    dashboard_mode = startup_project == nil,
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
  if startup_project then
    -- 復元後は一覧に全パターンを表示する。
    require("neovim-project.config").options.projects = M.projects()
  end
end

return M
