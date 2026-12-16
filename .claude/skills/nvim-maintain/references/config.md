> **Read this when:** Neovim work involves config structure, keymaps, health checks, or LSP setup for the repository's Neovim 0.12+ baseline.

# Neovim configuration reference

Inspect the checked-in files before proposing structure. Core modules are flat files under `lua/`, and every lazy.nvim spec lives in `lua/plugins.lua`.

## Bootstrap and module order

Keep `init.lua` small and follow the existing lazy.nvim bootstrap at the top of `lua/plugins.lua`. Core options, keymaps, and autocmds must load in the order required by the existing entry point. Treat `vim.loader.enable()` as version-aware: verify whether the required Neovim version already enables the loader before adding or retaining an explicit call.

Use lazy.nvim `opts` when a plugin follows `require(module).setup(opts)`. Use `config` for nonstandard setup, ordering, or multiple setup calls that `opts` cannot express.

## Keymaps

Inspect existing mappings before adding one:

```vim
:verbose nmap <leader>x
:verbose imap <C-x>
```

Give user-facing mappings a `desc`. Put global mappings with the existing core keymaps; put plugin-specific lazy triggers in the plugin spec's `keys`; put buffer-local LSP mappings in `on_attach` in `lua/lsp.lua`.

Done when the mapping has one owner, its mode and scope are intentional, and `:verbose map` identifies the expected source.

## LSP for Neovim 0.12+

Use the native configuration path. Keep nvim-lspconfig on the runtime path for its `lsp/<server>.lua` defaults. This repository does not use Mason: add servers through `enable_if_installed()` in `lua/lsp.lua`, which skips missing executables. The underlying API is:

```lua
vim.lsp.config("*", {
  capabilities = capabilities,
})

vim.lsp.config("ts_ls", {
  settings = {
    typescript = {},
  },
})

vim.lsp.enable("ts_ls")
```

Attach buffer-local behavior through the existing `on_attach`. Preserve server-provided defaults and verify effective clients with `:checkhealth vim.lsp` and `:LspInfo` where available.

## Treesitter

The repository still pins the legacy `nvim-treesitter` master branch (`require("nvim-treesitter.configs").setup(...)`) and skips it when no C compiler exists. The main branch is a different API generation: `require("nvim-treesitter").install(...)` plus native Neovim Treesitter APIs, eager loading, and the `tree-sitter` CLI. Never mix the two; migrate in one deliberate change.

## Health checks

```vim
:checkhealth
:checkhealth lazy
:checkhealth vim.lsp
:checkhealth nvim-treesitter
```

Use the health names reported by the installed versions rather than assuming historical providers such as `lspconfig` or `mason` expose a check.

## Completion gate

Done when config loads under the repository's required Neovim version, relevant health output is captured, the changed behavior is exercised, and no older API generation was introduced.
