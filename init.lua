-- init.lua

local platform = require("platform")

-- WSLでPATHが肥大化している場合の保険（必要に応じて）
if platform.is_wsl then
  local p = vim.env.PATH or ""
  -- /mnt/c などWindowsマウント由来を除外（必要なら条件を調整）
  local filtered = {}
  for part in string.gmatch(p, "[^:]+") do
    if not part:match("^/mnt/[a-zA-Z]/") then
      table.insert(filtered, part)
    end
  end
  vim.env.PATH = table.concat(filtered, ":")

  -- explorer.exe は成功時も終了コード 1 を返すため、結果を gx に返さない。
  vim.ui.open = function(path)
    local cmd = { "/mnt/c/Windows/explorer.exe" }
    if path:match("^%a[%w+.-]*://") then
      cmd[2] = path
    else
      local result = vim.system({ "wslpath", "-w", vim.fs.normalize(path) }, { text = true }):wait()
      if result.code ~= 0 then
        return nil, result.stderr or "wslpath に失敗しました"
      end
      cmd[2] = vim.trim(result.stdout)
    end
    vim.system(cmd, { detach = true })
  end
end

-- clipboard
-- unnamedplus を使う（既に利用中）
vim.opt.clipboard = "unnamedplus"

-- WSL で xclip がある場合だけ provider を明示する。
-- それ以外（Windows の win32yank など）は Neovim の自動検出に任せる。
if platform.is_wsl and platform.executable("xclip") then
  vim.g.clipboard = {
    name = "xclip-wsl2",
    copy = {
      ["+"] = "xclip -selection clipboard -in",
      ["*"] = "xclip -selection primary -in",
    },
    paste = {
      ["+"] = "xclip -selection clipboard -out",
      ["*"] = "xclip -selection primary -out",
    },
    cache_enabled = 1,
  }
end

-- Leader
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Providers（不要なものは無効化して起動を軽くする）
vim.g.loaded_python3_provider = 0
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0

vim.g.tex_flavor = "latex"

-- Settings / mappings / plugins
require("mapping")
require("set")
require("autocmd")
require("plugins")
require("ftmapping")
