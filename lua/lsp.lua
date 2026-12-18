-- lua/lsp.lua
-- ===============================
-- LSP 全体設定（Neovim 0.12 + nvim-lspconfig v2 前提）
-- 目的:
--  - lazy.nvim で遅延ロード（User FilePost(lua/lazy_events.lua)）を維持
--  - 自前 FileType ルーティングを捨て、vim.lsp.enable() に一本化して取りこぼし防止
-- ===============================

-- ---- utils ----
local platform = require("platform")

local function get_vue_language_server_dir()
  if not platform.executable("vue-language-server") then return nil end

  local executable_path = vim.fn.exepath("vue-language-server")
  if executable_path ~= "" then
    local parent = vim.fs.dirname(executable_path)
    local node_modules = platform.is_windows and (parent .. "/node_modules")
        or (parent .. "/../lib/node_modules")
    local path = vim.fs.normalize(node_modules .. "/@vue/language-server")
    if vim.uv.fs_stat(path) then return path end
  end

  if not platform.executable("npm") then return nil end
  local out = vim.fn.systemlist({ "npm", "-g", "root" })
  if vim.v.shell_error ~= 0 or not out[1] or out[1] == "" then return nil end
  local path = vim.fs.normalize(out[1] .. "/@vue/language-server")
  return vim.uv.fs_stat(path) and path or nil
end

-- ---- common ----
local base_cap = vim.lsp.protocol.make_client_capabilities()
local ok_cmp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
local capabilities = ok_cmp and cmp_lsp.default_capabilities(base_cap) or base_cap
vim.lsp.config("*", { capabilities = capabilities })

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("lsp_keymaps", { clear = true }),
  callback = function(ev)
    local bufnr = ev.buf
    local function map(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { silent = true, buffer = bufnr, desc = desc })
    end

    map("<leader>lc", vim.lsp.buf.declaration, "LSP declaration")
    map("<leader>ld", vim.lsp.buf.definition, "LSP definition")
    map("<leader>lh", vim.lsp.buf.hover, "LSP hover")
    map("<leader>li", vim.lsp.buf.implementation, "LSP implementation")
    map("<leader>lt", vim.lsp.buf.type_definition, "LSP type definition")
    map("<leader>lr", vim.lsp.buf.rename, "LSP rename")
    map("<leader>lf", function() vim.lsp.buf.format({ async = true }) end, "LSP format")

    map("<leader>le", vim.diagnostic.open_float, "Open diagnostic float")
    map("]q", function() vim.diagnostic.jump({ count = 1, float = true }) end, "Next diagnostic")
    map("[q", function() vim.diagnostic.jump({ count = -1, float = true }) end, "Previous diagnostic")
    map("<C-a>", vim.lsp.buf.code_action, "LSP code action")

    map("<leader>lk", function()
      require("telescope.builtin").lsp_references()
    end, "LSP references")
    map("<leader>ls", function()
      require("telescope.builtin").lsp_document_symbols()
    end, "LSP document symbols")
    map("<leader>lw", function()
      require("telescope.builtin").lsp_dynamic_workspace_symbols()
    end, "LSP workspace symbols")
  end,
})

local enabled = {}
local function enable_if_installed(name, cmd, cfg)
  if not platform.executable(cmd) then return false end
  if cfg then vim.lsp.config(name, cfg) end
  enabled[#enabled + 1] = name
  return true
end

-- ---- per-server (必要最小限の上書きだけ) ----

-- Python: pyright
enable_if_installed("pyright", "pyright-langserver")

-- TypeScript / JavaScript

do
  local vue_language_server_path = get_vue_language_server_dir()
  local vue_ts_plugin = nil
  local ts_enabled = false

  if vue_language_server_path then
    vue_ts_plugin = {
      name = "@vue/typescript-plugin",
      location = vue_language_server_path,
      languages = { "vue" },
      configNamespace = "typescript",
    }
  end

  if enable_if_installed("vtsls", "vtsls", vue_ts_plugin and {
      settings = {
        vtsls = {
          tsserver = {
            globalPlugins = {
              vue_ts_plugin,
            },
          },
        },
      },
      filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue" },
    } or nil) then
    ts_enabled = true
  elseif enable_if_installed("ts_ls", "typescript-language-server", vue_ts_plugin and {
      init_options = { plugins = { vue_ts_plugin } },
      filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue" },
    } or nil) then
    ts_enabled = true
  end

  if vue_ts_plugin and ts_enabled then
    enable_if_installed("vue_ls", "vue-language-server")
  end
end

enable_if_installed("eslint", "vscode-eslint-language-server")

-- Lua
enable_if_installed("lua_ls", "lua-language-server", {
  on_init = function(client)
    if client.workspace_folders then
      local path = client.workspace_folders[1].name
      if path ~= vim.fn.stdpath("config")
          and (vim.uv.fs_stat(path .. "/.luarc.json") or vim.uv.fs_stat(path .. "/.luarc.jsonc")) then
        return
      end
    end

    client.config.settings.Lua = vim.tbl_deep_extend("force", client.config.settings.Lua or {}, {
      runtime = {
        version = "LuaJIT",
        path = {
          "lua/?.lua",
          "lua/?/init.lua",
        },
      },
      diagnostics = { globals = { "vim" } },
      workspace = {
        checkThirdParty = false,
        library = {
          vim.env.VIMRUNTIME,
          vim.api.nvim_get_runtime_file("lua/lspconfig", false)[1],
        },
      },
      telemetry = { enable = false },
    })
  end,
  settings = {
    Lua = {},
  },
})

-- C/C++
enable_if_installed("clangd", "clangd")

-- Rust
enable_if_installed("rust_analyzer", "rust-analyzer")

-- JSON
enable_if_installed("jsonls", "vscode-json-language-server")

-- Vim script
enable_if_installed("vimls", "vim-language-server")

-- TeX
enable_if_installed("texlab", "texlab")
if not enable_if_installed("ltex_plus", "ltex-ls-plus") then
  enable_if_installed("ltex", "ltex-ls")
end

-- EFM (Markdown/Text)
if platform.executable("efm-langserver") then
  enable_if_installed("efm", "efm-langserver", require("lsp.efm_markdown").efm_extra_cfg())
end

enable_if_installed("marksman", "marksman")

-- HTML
enable_if_installed("html", "vscode-html-language-server")

-- CSS
enable_if_installed("cssls", "vscode-css-language-server")
enable_if_installed("css_variables", "css-variables-language-server")

-- ---- lsp_signature ----
pcall(function()
  require("lsp_signature").setup({
    floating_window = true,
    floating_window_above_cur_line = true,
    bind = true,
    handler_opts = { border = "single" },
    zindex = 10,
    doc_lines = 0,
  })
end)

-- ---- diagnostics ----
vim.diagnostic.config({
  virtual_text = { spacing = 1 },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "",
      [vim.diagnostic.severity.WARN]  = "",
      [vim.diagnostic.severity.INFO]  = "",
      [vim.diagnostic.severity.HINT]  = "",
    },
    numhl = {
      [vim.diagnostic.severity.ERROR] = "DiagnosticSignError",
      [vim.diagnostic.severity.WARN]  = "DiagnosticSignWarn",
      [vim.diagnostic.severity.INFO]  = "DiagnosticSignInfo",
      [vim.diagnostic.severity.HINT]  = "DiagnosticSignHint",
    },
  },
  underline = true,
  update_in_insert = false,
  severity_sort = true,
})

if #enabled > 0 then vim.lsp.enable(enabled) end
