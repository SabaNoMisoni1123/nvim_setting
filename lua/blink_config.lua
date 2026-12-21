-- lua/blink_config.lua
-- blink.cmp と LuaSnip の設定

local M = {}

-- blink.cmp は「日本語word」全体を 1 単語とみなすため、日本語の直後では英単語を補完できない。
-- カーソル直前が半角のときだけ、全角文字を同じバイト数の空白に見せて境目で区切る。
-- 公式の設定項目がないため内部関数を包む（v1 に固定しているのが前提）。
local function split_at_multibyte()
  local fuzzy = require("blink.cmp.fuzzy")
  local function mask(line, col)
    if line:sub(1, col):match("[%w_-]$") then
      return (line:gsub("[\128-\255]", " "))
    end
    return line
  end
  for _, name in ipairs({ "fuzzy", "get_keyword_range", "fuzzy_matched_indices" }) do
    local original = fuzzy[name]
    fuzzy[name] = function(line, col, ...) return original(mask(line, col), col, ...) end
  end
  local guess_edit_range = fuzzy.guess_edit_range
  fuzzy.guess_edit_range = function(item, line, col, ...)
    return guess_edit_range(item, mask(line, col), col, ...)
  end
end

-- blink.cmp は Insert mode に入った時点のマップを委譲先として記録する。
-- 同じキーを使うプラグインが後から読み込まれる場合は、いったん外して付け直す。
function M.release_keymaps(bufnr)
  for _, mode in ipairs({ "i", "s" }) do
    for _, mapping in ipairs(vim.api.nvim_buf_get_keymap(bufnr, mode)) do
      if vim.startswith(mapping.desc or "", "blink.cmp: ") then
        vim.api.nvim_buf_del_keymap(bufnr, mode, mapping.lhs)
      end
    end
  end
  -- Insert mode の外なら、次の InsertEnter で blink.cmp が付け直す
  vim.schedule(function()
    if package.loaded["blink.cmp"] and vim.api.nvim_get_current_buf() == bufnr and vim.fn.mode() == "i" then
      local mappings = require("blink.cmp.keymap").get_mappings(require("blink.cmp.config").keymap, "default")
      require("blink.cmp.keymap.apply").keymap_to_current_buffer(mappings)
    end
  end)
end

-- スニペットの読み込みは挿入モードに入るまで遅らせる（LSP のために補完を先に読み込んでも重くしない）
local function load_snippets()
  -- vim-snippets は低優先度で読み込む。
  require("luasnip.loaders.from_snipmate").lazy_load({
    paths = { vim.fs.joinpath(require("lazy.core.config").plugins["vim-snippets"].dir, "snippets") },
    default_priority = 1,
    override_priority = 1,
  })

  -- 自作スニペットを優先する。
  local cfg_dir = vim.fn.stdpath("config")
  require("luasnip.loaders.from_snipmate").lazy_load({
    paths = { vim.fs.joinpath(cfg_dir, "snippets") },
    default_priority = 10,
    override_priority = 10,
  })
  require("luasnip.loaders.from_lua").lazy_load({
    paths = { cfg_dir .. "/lua_snippets" },
  })

  -- プライベートスニペットは ~/.nvim_snippets/ へのリンクから読む。
  -- Windows: mklink /J %USERPROFILE%\.nvim_snippets "<実フォルダ>"
  -- WSL: ln -s "<実フォルダ>" ~/.nvim_snippets
  -- snipmate/ と lua/ を使い、リポジトリ内の同名トリガーより優先する。
  local private_root = vim.fs.joinpath(vim.uv.os_homedir(), ".nvim_snippets")
  local private_snipmate = vim.fs.joinpath(private_root, "snipmate")
  if vim.fn.isdirectory(private_snipmate) == 1 then
    require("luasnip.loaders.from_snipmate").lazy_load({
      paths = { private_snipmate },
      default_priority = 20,
      override_priority = 20,
    })
  end
  local private_lua = vim.fs.joinpath(private_root, "lua")
  if vim.fn.isdirectory(private_lua) == 1 then
    require("luasnip.loaders.from_lua").lazy_load({ paths = { private_lua } })
  end
end

function M.setup()
  split_at_multibyte()
  require("blink.cmp").setup({
    snippets = { preset = "luasnip" },
    keymap = {
      preset = "none",
      ["<Tab>"] = { "select_next", "fallback" },
      ["<S-Tab>"] = { "select_prev", "fallback" },
      ["<C-n>"] = { "select_next", "fallback" },
      ["<C-p>"] = { "select_prev", "fallback" },
      ["<Down>"] = { "select_next", "fallback" },
      ["<Up>"] = { "select_prev", "fallback" },
      ["<C-b>"] = { "scroll_documentation_up", "fallback" },
      ["<C-f>"] = { "scroll_documentation_down", "fallback" },
      ["<C-e>"] = { "cancel", "fallback" },
      -- 選択中の候補だけを確定し、未選択なら通常の改行
      ["<CR>"] = { "accept", "fallback" },
      ["<C-y>"] = { "accept", "fallback" },
      -- キー処理中は本文を変更できないため、展開とジャンプは vim.schedule で行う
      ["<C-k>"] = {
        function()
          local luasnip = require("luasnip")
          if not luasnip.expand_or_jumpable() then return false end
          vim.schedule(luasnip.expand_or_jump)
          return true
        end,
        "fallback",
      },
      ["<C-j>"] = {
        function()
          local luasnip = require("luasnip")
          if not luasnip.jumpable(-1) then return false end
          vim.schedule(function() luasnip.jump(-1) end)
          return true
        end,
        "fallback",
      },
    },
    completion = {
      -- 関数の確定時に () を自動で付けない
      accept = { auto_brackets = { enabled = false } },
      list = { selection = { preselect = false, auto_insert = true } },
      documentation = { auto_show = true, window = { border = "single" } },
      menu = {
        border = "single",
        draw = {
          columns = { { "kind_icon", "kind" }, { "label" }, { "source_name" } },
          components = {
            label = { width = { fill = true, max = 50 } },
            source_name = { text = function(ctx) return "[" .. ctx.source_name .. "]" end },
            kind_icon = {
              text = function(ctx)
                if ctx.source_name == "Path" then
                  local ok, devicons = pcall(require, "nvim-web-devicons")
                  if ok then
                    local icon = devicons.get_icon(ctx.label, nil, { default = true })
                    if icon then return icon .. ctx.icon_gap end
                  end
                end
                return ctx.kind_icon .. ctx.icon_gap
              end,
            },
          },
        },
      },
    },
    signature = { enabled = true, window = { border = "single" } },
    sources = {
      default = { "lsp", "snippets", "buffer", "path", "words" },
      per_filetype = {
        gitcommit = { "buffer", "words" },
        tex = { "mocword", "snippets", "buffer", "omni", "path", "words" },
        markdown = { "snippets", "lsp", "mocword", "buffer", "path", "words" },
        text = { "snippets", "lsp", "mocword", "buffer", "path", "words" },
      },
      providers = {
        lsp = { fallbacks = {}, score_offset = 50 },
        -- 1 文字も入力していないとき（./ や . の直後）は、パスや LSP だけを出す
        snippets = { score_offset = 30, min_keyword_length = 1 },
        buffer = { score_offset = 20, min_keyword_length = 1 },
        path = { score_offset = 10 },
        words = {
          name = "Look",
          module = "blink_words",
          opts = { kind = "look" },
          score_offset = 0,
          max_items = 15,
          min_keyword_length = function(ctx)
            local filetype = vim.bo[ctx.bufnr].filetype
            return (filetype == "markdown" or filetype == "text") and 1 or 2
          end,
        },
        mocword = {
          name = "mocword",
          module = "blink_words",
          opts = { kind = "mocword" },
          score_offset = 25,
        },
      },
    },
    cmdline = {
      keymap = {
        preset = "none",
        ["<Tab>"] = { "select_next", "fallback" },
        ["<S-Tab>"] = { "select_prev", "fallback" },
        ["<C-n>"] = { "select_next", "fallback" },
        ["<C-p>"] = { "select_prev", "fallback" },
        ["<C-e>"] = { "cancel", "fallback" },
        ["<C-y>"] = { "accept", "fallback" },
      },
      sources = function()
        local kind = vim.fn.getcmdtype()
        if kind == "/" or kind == "?" then return { "buffer" } end
        if kind == ":" then return { "cmdline", "path" } end
        return {}
      end,
      completion = {
        list = { selection = { preselect = false, auto_insert = true } },
        menu = { auto_show = true },
      },
    },
    -- Windows はビルド済みバイナリを取得できない環境があり、起動のたびにダウンロードを試みるため Lua 実装に固定する
    fuzzy = { implementation = require("platform").is_windows and "lua" or "prefer_rust" },
  })

  if vim.fn.mode():sub(1, 1) == "i" then
    load_snippets()
  else
    vim.api.nvim_create_autocmd("InsertEnter", { once = true, callback = load_snippets })
  end
end

return M
