-- lua/platform.lua
-- OS 判定と外部コマンド確認の集約。OS 分岐は各所で書かず、ここを参照する。

local M = {}

M.is_wsl = vim.fn.has("wsl") == 1
M.is_windows = vim.fn.has("win32") == 1
M.is_mac = vim.fn.has("mac") == 1
M.is_linux = vim.fn.has("linux") == 1 and not M.is_wsl

-- vim.fn.executable() は、見つからないコマンドで Windows だと 1 件 20ms ほどかかり、
-- 起動時の確認だけで 0.4 秒を超える。結果を state ディレクトリに保存して使い回す。
-- PATH が変わったとき、または TTL（24 時間）を過ぎたときは破棄する。
-- コマンドを導入した直後に反映したいときは :PlatformRefresh を実行する。
local cache_file = vim.fs.joinpath(vim.fn.stdpath("state"), "executables.json")
local ttl = 24 * 60 * 60
local cache = { path = vim.env.PATH, time = os.time(), result = {} }
local dirty = false

do
  local lines = vim.fn.filereadable(cache_file) == 1 and vim.fn.readfile(cache_file) or {}
  local ok, saved = pcall(vim.json.decode, table.concat(lines, "\n"))
  if ok and type(saved) == "table" and saved.path == cache.path
      and type(saved.result) == "table" and os.time() - (saved.time or 0) < ttl then
    cache = saved
  end
end

function M.executable(cmd)
  local found = cache.result[cmd]
  if found == nil then
    found = vim.fn.executable(cmd) == 1
    cache.result[cmd] = found
    dirty = true
  end
  return found
end

-- 候補のうち最初に見つかったコマンド名を返す（なければ nil）
function M.first_executable(cmds)
  for _, cmd in ipairs(cmds) do
    if M.executable(cmd) then
      return cmd
    end
  end
end

-- GUI のファイラーを開ける環境か。Linux は画面（X11 / Wayland）と xdg-open の両方が必要
function M.has_file_manager()
  if M.is_windows then
    return true
  end
  if M.is_wsl then
    return M.executable("/mnt/c/Windows/explorer.exe")
  end
  return M.is_linux and (vim.env.DISPLAY or vim.env.WAYLAND_DISPLAY) ~= nil and M.executable("xdg-open")
end

vim.api.nvim_create_autocmd("VimLeavePre", {
  group = vim.api.nvim_create_augroup("platform_executables", { clear = true }),
  callback = function()
    if dirty then
      vim.fn.mkdir(vim.fs.dirname(cache_file), "p")
      vim.fn.writefile({ vim.json.encode(cache) }, cache_file)
    end
  end,
})

vim.api.nvim_create_user_command("PlatformRefresh", function()
  cache = { path = vim.env.PATH, time = os.time(), result = {} }
  dirty = true
  vim.notify("外部コマンドの確認結果を破棄しました。次回起動から再確認します")
end, { desc = "外部コマンドの確認結果のキャッシュを破棄する" })

return M
