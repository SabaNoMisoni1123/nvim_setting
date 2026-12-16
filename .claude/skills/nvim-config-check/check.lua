-- 使い方は同じディレクトリの SKILL.md を参照
local failed = false
local function info(label, value) io.stdout:write(("INFO %s: %s\n"):format(label, value)) end
local function fail(label, value)
  failed = true
  io.stdout:write(("FAIL %s: %s\n"):format(label, value))
end

local function main()
  local platform = require("platform")
  local os_name = platform.is_wsl and "WSL" or platform.is_windows and "Windows" or platform.is_mac and "macOS" or "Linux"
  info("os", os_name)
  info("nvim", tostring(vim.version()))

  local lazy = require("lazy")
  local count = 0
  for _, plugin in ipairs(lazy.plugins()) do
    if not plugin._.installed then
      fail("not installed", plugin.name)
    else
      local ok, err = pcall(lazy.load, { plugins = { plugin.name } })
      if ok then count = count + 1 else fail("load " .. plugin.name, err) end
    end
  end
  info("plugins loaded", count)
  local disabled = vim.tbl_keys(require("lazy.core.config").spec.disabled)
  table.sort(disabled)
  info("plugins disabled (cond)", table.concat(disabled, ", "))

  -- lazy.nvim は config 内のエラーを pcall で捕まえず通知するため、メッセージも見る
  vim.wait(500)
  for line in vim.fn.execute("messages"):gmatch("[^\n]+") do
    if line:match("E%d+:") or line:match("[Ee]rror") or line:match("Failed") then fail("message", line) end
  end

  info("clipboard", vim.fn["provider#clipboard#Executable"]())
  local ok, err = pcall(vim.fn.getreg, "+")
  if not ok then fail("clipboard", err) end

  local lsp = {}
  for _, path in ipairs(vim.api.nvim_get_runtime_file("lsp/*.lua", true)) do
    local name = vim.fs.basename(path):gsub("%.lua$", "")
    if vim.lsp.is_enabled(name) then lsp[name] = true end
  end
  info("lsp enabled", table.concat(vim.fn.sort(vim.tbl_keys(lsp)), ", "))

  local missing = vim.tbl_filter(function(cmd) return not platform.executable(cmd) end,
    { "git", "rg", "node", "npm", "make", "gcc", "tree-sitter", "ctags", "pandoc", "marp", "claude" })
  info("missing commands", table.concat(missing, ", "))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then fail("check", err) end
io.stdout:flush()
vim.cmd(failed and "cquit 1" or "qall!")
