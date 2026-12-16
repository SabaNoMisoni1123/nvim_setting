-- lua/plugins.lua

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
local uv = vim.uv or vim.loop
local platform = require("platform")
local has_make = platform.executable("make")
local has_ctags = platform.first_executable({ "ctags", "exuberant-ctags", "universal-ctags" }) ~= nil
-- パーサーのビルドに必要（tree-sitter CLI は 0.26.1 以降）
local has_treesitter_tools = platform.executable("tree-sitter")
    and platform.executable("curl")
    and platform.executable("tar")
    and platform.first_executable({ "cc", "gcc", "clang", "cl" }) ~= nil

-- 開いているファイルの場所を起点にツリーを開閉する（ファイルでなければ作業フォルダ）
local function toggle_tree_at_file()
  local name = vim.api.nvim_buf_get_name(0)
  local dir = vim.bo.buftype == "" and name ~= "" and vim.fs.dirname(name) or nil
  if dir and vim.fn.isdirectory(dir) == 0 then
    dir = nil
  end
  require("nvim-tree.api").tree.toggle({ path = dir or vim.fn.getcwd(), find_file = dir ~= nil })
end

local words_file = "/usr/share/dict/words"

-- requires に書いた外部コマンドがない端末では、そのキーを登録しない
local function available_keys(keys)
  return vim.tbl_filter(function(key)
    local requires = key.requires
    key.requires = nil
    return requires == nil or platform.executable(requires)
  end, keys)
end
if not uv.fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    lazyrepo,
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out,                            "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- colorscheme（local_colorscheme.lua があればそれを優先）
local colorscheme_cfg_path = vim.fn.stdpath("config") .. "/local_colorscheme.lua"
local colorspec

if vim.fn.filereadable(colorscheme_cfg_path) == 1 then
  local cfg = dofile(colorscheme_cfg_path)
  colorspec = {
    cfg.repo,
    event = "UIEnter",
    priority = 1000,
    config = function()
      if type(cfg.cmd) == "string" and cfg.cmd ~= "" then
        vim.cmd(cfg.cmd)
      end
    end,
  }
else
  colorspec = {
    "morhetz/gruvbox",
    event = "UIEnter",
    priority = 1000,
    config = function()
      vim.cmd("colorscheme gruvbox")
    end,
  }
end

local todo_panel = require("todo_panel")
if platform.executable("rg") then
  todo_panel.create_user_commands()
end

require("lazy").setup({
    ---------------------------------------------------------------------------
    -- 基盤 / 見た目
    ---------------------------------------------------------------------------
    colorspec,

    {
      "nvim-tree/nvim-web-devicons",
      event = "VeryLazy",
      config = function()
        require("nvim-web-devicons").setup({
          override = {
            txt = { icon = "", color = "#89e051", cterm_color = "113", name = "Txt" },
            tex = { icon = "", color = "#3D6117", cterm_color = "22", name = "Tex" },
          },
        })
      end,
    },

    { "nvim-lua/plenary.nvim",   lazy = true },

    {
      "nvim-lualine/lualine.nvim",
      event = "VeryLazy",
      dependencies = { "nvim-tree/nvim-web-devicons" },
      config = function()
        require("lua_line")
      end,
    },

    ---------------------------------------------------------------------------
    -- Telescope
    ---------------------------------------------------------------------------
    {
      "nvim-telescope/telescope.nvim",
      version = "0.2.*",
      cmd = { "Telescope" },
      keys = available_keys({
        { "<Leader>ff", function() require("telescope.builtin").find_files() end,      desc = "Find files" },
        { "<Leader>fr", function() require("telescope.builtin").oldfiles() end,        desc = "Recent files" },
        { "<C-o>",      function() require("telescope.builtin").oldfiles() end,        desc = "Recent files" },
        { "<Leader>fc", function() require("telescope.builtin").command_history() end, desc = "Command history" },
        { "<Leader>fs", function() require("telescope.builtin").spell_suggest() end,   desc = "Spell suggest" },
        { "<Leader>fC", function() require("telescope.builtin").commands() end,        desc = "Commands" },
        { "<Leader>fg", function() require("telescope.builtin").live_grep() end,       desc = "Live grep", requires = "rg" },
        { "<C-_>",      function() require("telescope.builtin").live_grep() end,       desc = "Live grep", requires = "rg" },
        { "<C-g>",      function() todo_panel.open() end,                              desc = "TODO/FIX panel", requires = "rg" },
        { "<Leader>fT", function() require("telescope.builtin").treesitter() end,      desc = "Treesitter" },
        { "<Leader>fq", function() require("telescope.builtin").quickfix() end,        desc = "Quickfix" },
        { "<Leader>fh", function() require("telescope.builtin").help_tags() end,       desc = "Help tags" },
        { "<Leader>fm", function() require("telescope.builtin").man_pages() end,       desc = "Man pages", requires = "man" },
        {
          "<Leader>fd",
          function() require("telescope.builtin").diagnostics({ bufnr = 0 }) end,
          desc = "Buffer diagnostics"
        },
        {
          "/",
          function() require("telescope.builtin").current_buffer_fuzzy_find() end,
          desc = "Fuzzy find in buffer"
        },
        {
          "<C-f>",
          function() require("telescope.builtin").current_buffer_fuzzy_find() end,
          desc = "Fuzzy find in buffer"
        },
        { "<C-t>",      ":Telescope ",            desc = "Telescope prompt" },
        { "<Leader>ft", "<Cmd>TodoTelescope<CR>", desc = "TodoTelescope", requires = "rg" },
      }),
      dependencies = {
        "nvim-lua/plenary.nvim",
        { "nvim-telescope/telescope-fzf-native.nvim", build = "make", cond = has_make },
        "natecraddock/workspaces.nvim",
      },
      config = function()
        local actions = require("telescope.actions")
        require("telescope").setup({
          defaults = {
            mappings = {
              n = { ["q"] = actions.close, ["<esc>"] = actions.close },
              i = { ["<esc>"] = actions.close },
            },
            winblend = 15,
          },
          extensions = {
            fzf = { fuzzy = true, override_generic_sorter = true, override_file_sorter = true, case_mode = "smart_case" },
          },
        })
        pcall(require("telescope").load_extension, "fzf")
        pcall(require("telescope").load_extension, "workspaces")
      end,
    },

    ---------------------------------------------------------------------------
    -- workspaces.nvim
    ---------------------------------------------------------------------------
    {
      "natecraddock/workspaces.nvim",
      cmd = {
        "WorkspacesAdd",
        "WorkspacesAddDir",
        "WorkspacesRemove",
        "WorkspacesRemoveDir",
        "WorkspacesRename",
        "WorkspacesList",
        "WorkspacesListDirs",
        "WorkspacesOpen",
        "WorkspacesSyncDirs",
      },
      keys = {
        { "<leader>wa", "<cmd>WorkspacesAdd<cr>", desc = "Workspace: Add" },
        { "<leader>wo", "<cmd>Telescope workspaces<cr>", desc = "Workspace: Open (Telescope)" },
      },
      opts = {
        cd_type = "tab",
      },
    },

    ---------------------------------------------------------------------------
    -- project.nvim
    ---------------------------------------------------------------------------
    -- {
    --   "ahmedkhalf/project.nvim",
    --   keys = {
    --     { "<Leader>fp", "<Cmd>Telescope projects<CR>", desc = "Projects" },
    --   },
    --   dependencies = { "nvim-telescope/telescope.nvim" },
    --   config = function()
    --     require("project_nvim").setup({
    --       detection_methods = { "pattern", "lsp" },
    --       patterns = { ".git", "package.json", ".textlintrc.js", ".textlintrc", "pyproject.toml", "Makefile", "README.md" },
    --       show_hidden = true,
    --       silent_chdir = true,
    --       scope_chdir = "global",
    --     })
    --     pcall(require("telescope").load_extension, "projects")
    --   end,
    -- },

    ---------------------------------------------------------------------------
    -- LSP
    ---------------------------------------------------------------------------
    {
      "neovim/nvim-lspconfig",
      event = { "BufReadPre", "BufNewFile" },
      dependencies = {
        "ray-x/lsp_signature.nvim",
        "hrsh7th/cmp-nvim-lsp",
        "creativenull/efmls-configs-nvim",
      },
      config = function()
        require("lsp")
      end,
    },

    ---------------------------------------------------------------------------
    -- nvim-cmp
    ---------------------------------------------------------------------------
    {
      "hrsh7th/nvim-cmp",
      event = { "InsertEnter", "CmdlineEnter" },
      dependencies = {
        { "onsails/lspkind.nvim" },
        { "hrsh7th/cmp-nvim-lsp" },

        { "L3MON4D3/LuaSnip",                   build = has_make and "make install_jsregexp" or nil },
        { "honza/vim-snippets" },

        { "saadparwaiz1/cmp_luasnip" },
        { "octaltree/cmp-look", cond = platform.executable("look") },
        { "hrsh7th/cmp-omni" },
        { "hrsh7th/cmp-buffer" },
        { "hrsh7th/cmp-path" },
        { "hrsh7th/cmp-cmdline" },
        {
          "uga-rosa/cmp-dictionary",
          cond = vim.fn.filereadable(words_file) == 1,
          config = function()
            require("cmp_dictionary").setup({
              paths = { words_file },
              max_number_items = 50,
            })
          end,
        },
        { "yutkat/cmp-mocword" },
      },
      config = function()
        require("nvim_cmp")
      end,
    },

    ---------------------------------------------------------------------------
    -- Claude Code
    ---------------------------------------------------------------------------
    {
      "coder/claudecode.nvim",
      cond = platform.executable("claude"),
      cmd = {
        "ClaudeCode", "ClaudeCodeFocus", "ClaudeCodeSelectModel", "ClaudeCodeAdd",
        "ClaudeCodeSend", "ClaudeCodeTreeAdd", "ClaudeCodeStatus", "ClaudeCodeStart",
        "ClaudeCodeStop", "ClaudeCodeOpen", "ClaudeCodeClose", "ClaudeCodeDiffAccept",
        "ClaudeCodeDiffDeny", "ClaudeCodeCloseAllDiffs",
      },
      keys = {
        { "<Leader>ac", "<Cmd>ClaudeCode<CR>",            desc = "Claude: toggle" },
        { "<Leader>af", "<Cmd>ClaudeCodeFocus<CR>",       desc = "Claude: focus" },
        { "<Leader>ar", "<Cmd>ClaudeCode --resume<CR>",   desc = "Claude: resume" },
        { "<Leader>aC", "<Cmd>ClaudeCode --continue<CR>", desc = "Claude: continue" },
        { "<Leader>am", "<Cmd>ClaudeCodeSelectModel<CR>", desc = "Claude: select model" },
        { "<Leader>ab", "<Cmd>ClaudeCodeAdd %<CR>",       desc = "Claude: add current file" },
        { "<Leader>as", "<Cmd>ClaudeCodeSend<CR>",        desc = "Claude: send selection",  mode = "x" },
        { "<Leader>as", "<Cmd>ClaudeCodeTreeAdd<CR>",     desc = "Claude: add file",        ft = "NvimTree" },
        { "<Leader>aa", "<Cmd>ClaudeCodeDiffAccept<CR>",  desc = "Claude: accept diff" },
        { "<Leader>ad", "<Cmd>ClaudeCodeDiffDeny<CR>",    desc = "Claude: deny diff" },
      },
      init = function()
        -- <Esc> は Claude の中断に使うため、ここだけグローバルの割り当てを外す
        vim.api.nvim_create_autocmd("TermOpen", {
          group = vim.api.nvim_create_augroup("claude_terminal", { clear = true }),
          pattern = "term://*//*:*claude*",
          callback = function(args)
            vim.keymap.set("t", "<Esc>", "<Esc>", { buffer = args.buf, desc = "Send Esc to Claude" })
          end,
        })
      end,
      opts = {
        terminal = { provider = "native" },
      },
    },

    ---------------------------------------------------------------------------
    -- filer
    ---------------------------------------------------------------------------
    {
      "nvim-tree/nvim-tree.lua",
      cmd = { "NvimTreeToggle", "NvimTreeOpen", "NvimTreeFocus", "NvimTreeFindFile" },
      keys = {
        { "<C-n>",     toggle_tree_at_file, desc = "Toggle NvimTree at current file" },
        { "<C-b>",     toggle_tree_at_file, desc = "Toggle NvimTree at current file" },
        { "<Leader>n", "<Cmd>NvimTreeFocus<CR>",                  desc = "Focus NvimTree" },
        { "<Leader>d", toggle_tree_at_file, desc = "Toggle NvimTree at current file" },
        { "st",        "<Cmd>tabnew<CR><Cmd>NvimTreeOpen<CR>",    desc = "Open NvimTree in new tab" },
      },
      dependencies = { "nvim-tree/nvim-web-devicons" },
      init = function()
        -- `nvim フォルダ名` や `:edit フォルダ名` の時点では未ロードなので、ここで読み込む
        vim.api.nvim_create_autocmd("BufEnter", {
          group = vim.api.nvim_create_augroup("nvim_tree_directory", { clear = true }),
          callback = function(args)
            if package.loaded["nvim-tree"] then
              return true
            end
            if vim.fn.isdirectory(vim.api.nvim_buf_get_name(args.buf)) == 1 then
              require("lazy").load({ plugins = { "nvim-tree.lua" } })
              vim.api.nvim_exec_autocmds("BufEnter", { group = "NvimTree", buffer = args.buf })
              return true
            end
          end,
        })
      end,
      config = function()
        require("nvim_tree")
      end,
    },

    ---------------------------------------------------------------------------
    -- treesitter
    ---------------------------------------------------------------------------
    {
      "nvim-treesitter/nvim-treesitter",
      branch = "main",
      lazy = false, -- main は遅延ロード非対応
      build = ":TSUpdate",
      cond = has_treesitter_tools,
      config = function()
        require("treesitter_config").setup()
      end,
    },

    ---------------------------------------------------------------------------
    -- overseer
    ---------------------------------------------------------------------------
    {
      "stevearc/overseer.nvim",
      cmd = {
        "OverseerOpen",
        "OverseerClose",
        "OverseerToggle",
        "OverseerRun",
        "OverseerShell",
        "OverseerTaskAction",
      },
      keys = {
        { "<Leader>x", "<Cmd>OverseerRun<CR>",    desc = "Run task" },
        { "<Leader>o", "<Cmd>OverseerToggle<CR>", desc = "Toggle task list" },
      },
      config = function()
        require("overseer").setup({
          templates = {
            "markdown2html",
            "python",
            "builtin",
          }
        })
      end,
    },

    ---------------------------------------------------------------------------
    -- comment
    ---------------------------------------------------------------------------
    {
      "preservim/nerdcommenter",
      keys = {
        {
          "<Leader>c<Leader>",
          "<Plug>NERDCommenterToggle",
          mode = { "n", "v" },
          remap = true,
          silent = true,
          desc = "Toggle comment"
        },
      },
      init = function()
        vim.g.NERDCreateDefaultMappings = 0
      end,
      config = function()
        vim.g.NERDSpaceDelims = 1
        vim.g.NERDDefaultAlign = "left"
        vim.g.NERDCreateDefaultMappings = 0
        vim.keymap.set("n", "<Leader>c<Leader>", "<Plug>NERDCommenterToggle",
          { remap = true, silent = true, desc = "Toggle comment" })
        vim.keymap.set("v", "<Leader>c<Leader>", "<Plug>NERDCommenterToggle",
          { remap = true, silent = true, desc = "Toggle comment" })
      end,
    },

    {
      "folke/todo-comments.nvim",
      dependencies = { "nvim-lua/plenary.nvim" },
      event = { "BufReadPost", "BufNewFile" },
      cmd = { "TodoTelescope", "TodoQuickFix", "TodoLocList" },
      config = function()
        require("todo-comments").setup({
          signs = true,
          sign_priority = 8,
          merge_keywords = false,
          keywords = {
            FIX  = { icon = "", color = "error", alt = { "FIXME:", "BUG:", "FIXIT:", "ISSUE:", "FIX:" } },
            TODO = { icon = "", color = "info", alt = { "TODO:" } },
            HACK = { icon = "", color = "warning", alt = { "HACK:" } },
            WARN = { icon = "", color = "warning", alt = { "WARNING:", "XXX:", "WARN:" } },
            PERF = { icon = "", color = "info", alt = { "OPTIM:", "PERFORMANCE:", "OPTIMIZE:", "PERF:" } },
            NOTE = { icon = "", color = "hint", alt = { "INFO:", "MEMO:", "HINT:", "WATCHME:", "NOTE:" } },
            TEST = { icon = "", color = "test", alt = { "TESTING:", "PASSED:", "FAILED:", "TEST:" } },
          },
          highlight = {
            before = "",
            keyword = "wide",
            after = "fg",
            pattern = [[^(((KEYWORDS):\s))]],
            comments_only = false,
          },
          search = {
            pattern = [[^(KEYWORDS):\s]],
          },
        })
      end,
    },

    {
      "lukas-reineke/indent-blankline.nvim",
      event = "VeryLazy",
      dependencies = { "nvim-treesitter/nvim-treesitter" },
      config = function()
        require("ibl").setup({ indent = { char = "|" } })
      end,
    },

    ---------------------------------------------------------------------------
    -- ctag
    ---------------------------------------------------------------------------
    { "soramugi/auto-ctags.vim", lazy = true, cond = has_ctags },

    {
      "preservim/tagbar",
      cond = has_ctags,
      keys = {
        { "<Leader>t", "<Cmd>TagbarToggle<CR>", desc = "Tagbar" },
      },
      dependencies = { "soramugi/auto-ctags.vim" },
      config = function()
        vim.g.tagbar_map_togglesort = "S"
        vim.g.tagbar_map_togglepause = "T"
        vim.g.tagbar_map_toggleautoclose = "C"
        vim.g.auto_ctags_set_tags_option = 1
        vim.g.tagbar_width = 30
        vim.g.tagbar_type_go = {
          ctagstype = "go",
          kinds = {
            "p:package",
            "i:imports:1",
            "c:constants",
            "v:variables",
            "t:types",
            "n:interfaces",
            "w:fields",
            "e:embedded",
            "m:methods",
            "r:constructor",
            "f:functions",
          },
          sro = ".",
          kind2scope = {
            t = "ctype",
            n = "ntype",
          },
          scope2kind = {
            ctype = "t",
            ntype = "n",
          },
          ctagsbin = "gotags",
          ctagsargs = "-sort -silent",
        }
      end,
    },

    ---------------------------------------------------------------------------
    -- git
    ---------------------------------------------------------------------------
    {
      "petertriho/nvim-scrollbar",
      cmd = { "ScrollbarToggle" },
      keys = {
        { "<C-s>", "<Cmd>ScrollbarToggle<CR>", desc = "Toggle Scrollbar" },
      },
      config = function()
        require("scrollbar").setup({
          set_highlights = true,
          scrollbar = {
            visibility = "active",
            unit = "line",
            max_lines = false,
            throttle_ms = 100,
            thumb = {
              text = " ",
              blend = 30,
              color = nil,
              color_nr = nil,
              highlight = "CursorColumn",
              hide_if_all_visible = true,
            },
          },
        })
      end,
    },

    {
      "lewis6991/gitsigns.nvim",
      event = "VeryLazy",
      dependencies = { "petertriho/nvim-scrollbar" },
      config = function()
        require("gitsigns").setup({
          signs = {
            add          = { text = "│" },
            change       = { text = "│" },
            delete       = { text = "_" },
            topdelete    = { text = "‾" },
            changedelete = { text = "~" },
            untracked    = { text = "┆" },
          },
        })
        pcall(function()
          require("scrollbar.handlers.gitsigns").setup()
        end)
      end,
    },

    {
      "NeogitOrg/neogit",
      cmd = { "Neogit" },
      dependencies = { "nvim-lua/plenary.nvim" },
      keys = {
        { "<Leader>gs", "<Cmd>Neogit<CR>", desc = "Neogit" },
      },
      config = function()
        require("neogit").setup({ disable_insert_on_commit = true })
      end,
    },

    {
      "akinsho/git-conflict.nvim",
      event = "BufReadPost", -- 競合の検出とキーの登録に必要
      cmd = {
        "GitConflictChooseOurs", "GitConflictChooseTheirs",
        "GitConflictChooseBoth", "GitConflictChooseNone",
        "GitConflictNextConflict", "GitConflictPrevConflict",
        "GitConflictChooseBase", "GitConflictListQf", "GitConflictRefresh",
      },
      config = function()
        require("git-conflict").setup({})
      end,
    },

    {
      "sindrets/diffview.nvim",
      keys = {
        { "<Leader>gd", "<Cmd>DiffviewOpen<CR>",  desc = "DiffviewOpen" },
        { "<Leader>gq", "<Cmd>DiffviewClose<CR>", desc = "DiffviewClose" },
      },
      dependencies = { "nvim-lua/plenary.nvim" },
    },

    ---------------------------------------------------------------------------
    -- translate / memo / utility
    ---------------------------------------------------------------------------
    {
      "voldikss/vim-translator",
      cond = platform.first_executable({ "python3", "python" }) ~= nil,
      cmd = "Translate",
      keys = {
        { "<Leader>x", ":'<,'>Translate<CR>", mode = { "v", "x" }, desc = "Translate selection" },
      },
      init = function()
        vim.g.translator_target_lang = "ja"
        vim.g.translator_default_engines = { "google" }
        vim.g.translator_window_type = "popup"
        vim.g.translator_window_max_width = 0.6
        vim.g.translator_window_max_height = 0.6
      end,
    },
    {
      "potamides/pantran.nvim",
      cond = platform.executable("curl"),
      cmd = { "Pantran", "PantranSmart", "PantranEngine" },
      config = function()
        require("pantran_config").setup()
      end,
    },

    {
      "glidenote/memolist.vim",
      cond = (vim.env.MEMO_DIR or "") ~= "",
      keys = {
        { "<Leader><Leader>mn", "<Cmd>MemoNew<CR>",  desc = "MemoNew" },
        { "<Leader><Leader>ml", "<Cmd>MemoList<CR>", desc = "MemoList" },
        { "<Leader><Leader>mg", "<Cmd>MemoGrep<CR>", desc = "MemoGrep" },
      },
      config = function()
        vim.g.memolist_path                 = "$MEMO_DIR"
        vim.g.memolist_memo_date            = "%Y%m%d-%H%M"
        vim.g.memolist_vimfiler_option      = "-split -winwidth=50 -simple"
        vim.g.memolist_memo_suffix          = "md"
        vim.g.memolist_filename_date        = "%y%m%d_"
        vim.g.memolist_delimiter_yaml_start = "---"
        vim.g.memolist_delimiter_yaml_end   = "---"
      end,
    },

    { "junegunn/vim-easy-align",    keys = { { "ga", mode = "x", desc = "EasyAlign" } } },

    {
      "nvim-mini/mini.pairs",
      event = "InsertEnter",
      config = function()
        require("mini.pairs").setup({})
      end,
    },

    {
      "t9md/vim-quickhl",
      keys = {
        { "<Leader>m", mode = "n", desc = "Quickhl mark" },
        { "<Leader>m", mode = "x", desc = "Quickhl mark" },
        { "<Leader>M", mode = "n", desc = "Quickhl reset" },
        { "<Leader>M", mode = "x", desc = "Quickhl reset" },
      },
      config = function()
        vim.keymap.set("n", "<Leader>m", "<Plug>(quickhl-manual-this)",
          { remap = true, silent = true, desc = "Quickhl mark" })
        vim.keymap.set("x", "<Leader>m", "<Plug>(quickhl-manual-this)",
          { remap = true, silent = true, desc = "Quickhl mark" })
        vim.keymap.set("n", "<Leader>M", "<Plug>(quickhl-manual-reset)",
          { remap = true, silent = true, desc = "Quickhl reset" })
        vim.keymap.set("x", "<Leader>M", "<Plug>(quickhl-manual-reset)",
          { remap = true, silent = true, desc = "Quickhl reset" })
      end,
    },

    {
      "easymotion/vim-easymotion",
      keys = {
        { "<Leader>e",  "<Plug>(easymotion-prefix)", remap = true, silent = true, desc = "EasyMotion" },
        { "<Leader>ed", "<Plug>(easymotion-bd-w)",   remap = true, silent = true, desc = "EasyMotion word" },
      },
    },

    {
      "tyru/open-browser.vim",
      keys = {
        {
          "<Leader>b",
          "<Plug>(openbrowser-smart-search)",
          mode = "n",
          remap = true,
          silent = true,
          desc =
          "OpenBrowser search"
        },
        {
          "<Leader>b",
          "<Plug>(openbrowser-smart-search)",
          mode = "x",
          remap = true,
          silent = true,
          desc =
          "OpenBrowser search"
        },
      },
    },

    ---------------------------------------------------------------------------
    -- filetype
    ---------------------------------------------------------------------------
    {
      "lervag/vimtex",
      cond = platform.executable("latexmk"),
      ft = { "tex" },
      init = function()
        vim.g.vimtex_syntax_conceal_disable = 1
        vim.g.vimtex_mappings_enabled = 0

        vim.g.vimtex_compiler_latexmk = {
          build_dir = "",
          callback = 1,
          continuous = 1,
          executable = "latexmk",
          hooks = {},
          options = {
            "-verbose",
            "-file-line-error",
            "-synctex=1",
            "-interaction=nonstopmode",
            "-interaction=nonstopmode",
          },
        }

        vim.g.vimtex_quickfix_ignore_filters = {
          "Font Warning",
          "Underfull",
        }

        local ostype = vim.loop.os_uname().sysname
        if ostype == "Darwin" then
          vim.g.vimtex_view_method = "skim"
          vim.g.vimtex_view_skim_sync = 1
          vim.g.vimtex_view_skim_activate = 1
        elseif ostype == "Linux" then
          if vim.fn.executable("zathura") == 1 then
            vim.g.vimtex_view_method = "zathura"
          else
            vim.g.vimtex_view_method = "general"
            vim.g.vimtex_view_general_viewer = "evince"
          end
        end
      end,
      config = function()
        vim.keymap.set("n", "<localLeader>ll", "<Plug>(vimtex-compile)",
          { remap = true, silent = true, desc = "VimTeX compile" })
        vim.keymap.set("n", "<localLeader>lv", "<Plug>(vimtex-view)",
          { remap = true, silent = true, desc = "VimTeX view" })
      end,
    },

    {
      "mattn/emmet-vim",
      event = "InsertEnter",
      ft = { "html", "htm", "md", "markdown", "vue" },
      init = function()
        vim.g.user_emmet_leader_key = ",,"
      end,
    },

    {
      "creativenull/efmls-configs-nvim",
      ft = { "markdown" }, -- markdown を開いた時だけロード
    },

    {
      "preservim/vim-markdown",
      ft = { "markdown" },
      config = function()
        vim.g.vim_markdown_no_default_key_mappings = 1
        vim.g.vim_markdown_conceal = 0
        vim.g.vim_markdown_conceal_code_blocks = 0
        vim.g.vim_markdown_math = 1
        vim.g.vim_markdown_new_list_item_indent = 0
      end,
    },

    {
      "iamcco/markdown-preview.nvim",
      cond = platform.executable("node"),
      ft = { "markdown" },
      cmd = { "MarkdownPreview", "MarkdownPreviewToggle", "MarkdownPreviewStop" },
      -- 付属の mkdp#util#install() は、遅延ロード中は呼べず (E117)、'shell' の設定次第で
      -- 無言のまま失敗する。そのため付属のインストーラを直接実行する。
      build = function(plugin)
        local app = vim.fs.joinpath(plugin.dir, "app")
        local package = vim.json.decode(table.concat(vim.fn.readfile(vim.fs.joinpath(plugin.dir, "package.json")), "\n"))
        local tag = "v" .. package.version
        local cmd = platform.is_windows
            and { "cmd.exe", "/c", (vim.fs.joinpath(app, "install.cmd"):gsub("/", "\\")), tag }
            or { vim.fs.joinpath(app, "install.sh"), tag }
        local result = vim.system(cmd, { cwd = app, text = true }):wait()
        if result.code ~= 0 or #vim.fn.glob(app .. "/bin/markdown-preview-*", true, true) == 0 then
          error("markdown-preview のビルドに失敗: " .. (result.stderr ~= "" and result.stderr or result.stdout))
        end
      end,
      init = function()
        vim.g.mkdp_filetypes = { "markdown" }
        vim.g.mkdp_theme = 'light'
        vim.g.mkdp_markdown_css = vim.fn.stdpath("config") .. "/assets/my_style.css"
        vim.g.mkdp_preview_options = {
          mkit = {},
          katex = {},
          uml = {},
          maid = {},
          disable_sync_scroll = 0,
          sync_scroll_type = "middle",
          hide_yaml_meta = 1,
          sequence_diagrams = {},
          flowchart_diagrams = {},
          content_editable = false,
          disable_filename = 1,
          toc = {},
        }
      end,
      -- copy cmd.exe to wsl env
    },

    -- {
    --   "HakonHarnes/img-clip.nvim",
    --   cmd = { "PasteImage", "ImgClipDebug", "ImgClipConfig" },
    --   keys = {
    --     { "<Leader>p", "<Cmd>PasteImage<CR>", desc = "Paste image from clipboard" },
    --   },
    --   opts = function()
    --     return require("img_clip").opts()
    --   end,
    -- },

    ---------------------------------------------------------------------------
    -- textobj 系（vimscript）
    ---------------------------------------------------------------------------
    { "kana/vim-textobj-user",             lazy = true },

    {
      "kana/vim-textobj-syntax",
      keys = { { "ay", mode = "o" }, { "iy", mode = "o" }, { "ay", mode = "v" }, { "iy", mode = "v" } },
      dependencies = { "kana/vim-textobj-user" },
      config = function()
        vim.keymap.set("o", "ay", "<Plug>(textobj-syntax-a)", { remap = true, desc = "Syntax text object around" })
        vim.keymap.set("o", "iy", "<Plug>(textobj-syntax-i)", { remap = true, desc = "Syntax text object inside" })
        vim.keymap.set("v", "ay", "<Plug>(textobj-syntax-a)", { remap = true, desc = "Syntax text object around" })
        vim.keymap.set("v", "iy", "<Plug>(textobj-syntax-i)", { remap = true, desc = "Syntax text object inside" })
      end,
    },

    {
      "thinca/vim-textobj-between",
      keys = { { "af", mode = "o" }, { "if", mode = "o" }, { "af", mode = "v" }, { "if", mode = "v" } },
      dependencies = { "kana/vim-textobj-user" },
      config = function()
        vim.g.textobj_between_no_default_key_mappings = 1
        vim.keymap.set("o", "af", "<Plug>(textobj-between-a)", { remap = true, desc = "Between text object around" })
        vim.keymap.set("o", "if", "<Plug>(textobj-between-i)", { remap = true, desc = "Between text object inside" })
        vim.keymap.set("v", "af", "<Plug>(textobj-between-a)", { remap = true, desc = "Between text object around" })
        vim.keymap.set("v", "if", "<Plug>(textobj-between-i)", { remap = true, desc = "Between text object inside" })
      end,
    },

    { "kana/vim-operator-user",            lazy = true },
    { "osyo-manga/vim-textobj-multiblock", lazy = true, dependencies = { "kana/vim-textobj-user" } },

    {
      "rhysd/vim-operator-surround",
      keys = {
        { "sa",  mode = "v" }, { "sd", mode = "v" }, { "sr", mode = "v" },
        { "sdd", mode = "n" }, { "srr", mode = "n" },
      },
      dependencies = { "kana/vim-operator-user", "osyo-manga/vim-textobj-multiblock" },
      config = function()
        vim.keymap.set("v", "sa", "<Plug>(operator-surround-append)", { remap = true, desc = "Surround append" })
        vim.keymap.set("v", "sd", "<Plug>(operator-surround-delete)", { remap = true, desc = "Surround delete" })
        vim.keymap.set("v", "sr", "<Plug>(operator-surround-replace)", { remap = true, desc = "Surround replace" })
        vim.keymap.set("n", "sdd", "<Plug>(operator-surround-delete)<Plug>(textobj-multiblock-a)",
          { remap = true, desc = "Surround delete block" })
        vim.keymap.set("n", "srr", "<Plug>(operator-surround-replace)<Plug>(textobj-multiblock-a)",
          { remap = true, desc = "Surround replace block" })
      end,
    },

    {
      "kana/vim-textobj-entire",
      keys = {
        { "av", mode = "o" }, { "iv", mode = "o" },
        { "av", mode = "v" }, { "iv", mode = "v" },
      },
      dependencies = { "kana/vim-textobj-user" },
    },

    { "fuenor/jpmoveword.vim", event = { "BufReadPost", "BufNewFile" } },
  },
  {
    ui = { border = "single" },
    rocks = { enabled = false },
    ---------------------------------------------------------------------------
    -- runtime標準pluginの無効化
    ---------------------------------------------------------------------------
    performance = {
      cache = { enabled = true },
      reset_packpath = true,
      rtp = {
        reset = true,
        disabled_plugins = {
          "gzip",
          "tarPlugin",
          "zipPlugin",
          "tohtml",
          "tutor",
          "man",
          "netrwPlugin",
          "matchit",
          -- "matchparen",
          -- "shada",
          -- "spellfile",
          -- "rplugin",
          -- "osc52",
        },
      },
    },
  })
