-- lua/platform.lua
-- OS 判定と外部コマンド確認の集約。OS 分岐は各所で書かず、ここを参照する。

local M = {}

M.is_wsl = vim.fn.has("wsl") == 1
M.is_windows = vim.fn.has("win32") == 1
M.is_mac = vim.fn.has("mac") == 1
M.is_linux = vim.fn.has("linux") == 1 and not M.is_wsl

function M.executable(cmd)
  return vim.fn.executable(cmd) == 1
end

-- 候補のうち最初に見つかったコマンド名を返す（なければ nil）
function M.first_executable(cmds)
  for _, cmd in ipairs(cmds) do
    if M.executable(cmd) then
      return cmd
    end
  end
end

return M
