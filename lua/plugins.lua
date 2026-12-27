-- lua/plugins.lua

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
local platform = require("platform")
local has_make = platform.executable("make")
local has_ctags = platform.first_executable({ "ctags", "exuberant-ctags", "universal-ctags" }) ~= nil
-- パーサーのビルドに必要（tree-sitter CLI は 0.26.1 以降）
local has_treesitter_tools = platform.executable("tree-sitter")
    and platform.executable("curl")
    and platform.executable("tar")
    and platform.first_executable({ "cc", "gcc", "clang", "cl" }) ~= nil

-- requires に書いた外部コマンドがない端末では、そのキーを登録しない
local function available_keys(keys)
  return vim.tbl_filter(function(key)
    local requires = key.requires
    key.requires = nil
    return requires == nil or platform.executable(requires)
  end, keys)
end
if not vim.uv.fs_stat(lazypath) then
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
    lazy = false,
    priority = 1000,
    config = function()
      if type(cfg.cmd) == "string" and cfg.cmd ~= "" then
        vim.cmd(cfg.cmd)
      end
    end,
  }
else
  colorspec = {
    "ellisonleao/gruvbox.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      vim.cmd("colorscheme gruvbox")
    end,
  }
end

require("lazy_events").setup()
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

    -- コマンドライン、input() の入力欄、メッセージ、通知をポップアップにする
    {
      "folke/noice.nvim",
      event = "VeryLazy",
      dependencies = {
        "MunifTanjim/nui.nvim",
        -- 通知のポップアップ表示に使う。notifier 以外は有効にしない
        {
          -- 起動時は notifier だけ有効にする。他の機能は下のキーを押したときに初めて読み込まれる
          "folke/snacks.nvim",
          keys = {
            { "<Leader>z", function() require("snacks").scratch() end,        desc = "Scratch buffer" },
            { "<Leader>Z", function() require("snacks").scratch.select() end, desc = "Select scratch buffer" },
            -- 執筆に集中するモード（中央寄せ + 非アクティブ部分を暗くする）。もう一度押すと戻る
            { "<C-z>",     function() require("snacks").zen() end,            desc = "Zen mode" },
            {
              "<Leader>go",
              function() require("snacks").gitbrowse() end,
              mode = { "n", "x" },
              desc = "Git: open in browser",
            },
          },
          opts = {
            notifier = { enabled = true },
            -- 長い行は切り詰めずに折り返す
            styles = { notification = { wo = { wrap = true } } },
          },
        },
      },
      keys = {
        { "<Leader>fn", "<Cmd>Noice telescope<CR>", desc = "Message history" },
        { "<Leader>fN", "<Cmd>Noice dismiss<CR>",   desc = "Dismiss notifications" },
        -- コマンドの出力を、メッセージではなくポップアップで見る（例: :lua =vim.lsp.get_clients()）
        {
          "<S-CR>",
          function() require("noice").redirect(vim.fn.getcmdline()) end,
          mode = "c",
          desc = "Redirect cmdline output",
        },
      },
      opts = {
        presets = {
          -- 長いメッセージは分割ウィンドウに出し、LSP のポップアップには枠を付ける
          long_message_to_split = true,
          lsp_doc_border = true,
        },
        routes = {
          -- 「書き込み」の通知は、短い表示にとどめる
          { filter = { event = "msg_show", kind = "", find = "written" }, view = "mini" },
        },
        -- コマンドラインの補完は blink.cmp が担う
        popupmenu = { enabled = false },
        lsp = {
          -- hover の Markdown を noice で整形する
          override = {
            ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
            ["vim.lsp.util.stylize_markdown"] = true,
          },
          -- signature help は blink.cmp が担う
          signature = { enabled = false },
          -- noice のハンドラは不具合でサーバーのメッセージが消えるため、標準の処理（vim.notify 経由で通知）を使う
          message = { enabled = false },
        },
      },
    },

    {
      "folke/which-key.nvim",
      event = "VeryLazy",
      opts = {
        -- Select mode はスニペットの入力中に使うため対象外にする
        -- 1 文字のキーは自動では対象にならないため、s は明示する
        triggers = { { "<auto>", mode = "nxo" }, { "s", mode = "n" } },
        spec = {
          { "<Leader>a",         group = "Claude" },
          { "<Leader>c",         group = "Comment" },
          { "<Leader>e",         group = "Jump" },
          { "<Leader>f",         group = "Find" },
          { "<Leader>g",         group = "Git" },
          { "<Leader>w",         group = "Project / Save all" },
          { "s",                 group = "Window / Tab" },
        },
      },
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
      end,
    },

    ---------------------------------------------------------------------------
    -- neovim-project
    ---------------------------------------------------------------------------
    {
      "coffebar/neovim-project",
      lazy = true,
      cmd = { "NeovimProjectDiscover", "NeovimProjectHistory", "NeovimProjectLoad", "NeovimProjectLoadHist", "NeovimProjectLoadRecent" },
      dependencies = {
        "nvim-lua/plenary.nvim",
        "Shatur/neovim-session-manager",
      },
      keys = {
        { "<Leader>wo", "<Cmd>NeovimProjectDiscover history<CR>", desc = "Project: open" },
        { "<Leader>wh", "<Cmd>NeovimProjectHistory<CR>",          desc = "Project: history" },
        { "<Leader>wl", "<Cmd>NeovimProjectLoadRecent<CR>",       desc = "Project: open previous" },
      },
      init = function()
        -- 復元したファイルにも filetype の設定が効くよう、全設定の読み込み後にセッションを開く。
        -- lazy.nvim の event は nested にならず、復元時に FileType などが発火しないため使わない。
        vim.api.nvim_create_autocmd("VimEnter", {
          group = vim.api.nvim_create_augroup("neovim_project_load", { clear = true }),
          once = true,
          nested = true,
          callback = function()
            -- 復元対象がなければ起動時には読み込まない。
            if require("project_config").prepare_startup() then
              require("lazy").load({ plugins = { "neovim-project" } })
            end
          end,
        })
      end,
      config = function()
        require("project_config").setup()
      end,
    },

    ---------------------------------------------------------------------------
    -- LSP
    ---------------------------------------------------------------------------
    {
      "neovim/nvim-lspconfig",
      event = "User FilePost",
      dependencies = {
        "saghen/blink.cmp",
        "creativenull/efmls-configs-nvim",
      },
      config = function()
        require("lsp")
      end,
    },

    ---------------------------------------------------------------------------
    -- 補完
    ---------------------------------------------------------------------------
    {
      "saghen/blink.cmp",
      -- v2 は破壊的変更が続いているため v1 に固定する（タグ版はビルド済みバイナリを使える）
      version = "1.*",
      event = { "InsertEnter", "CmdlineEnter" },
      config = function()
        require("blink_config").setup()
      end,
    },

    -- blink.cmp のスニペット機能。require されたときに読み込まれる
    { "L3MON4D3/LuaSnip", lazy = true, build = has_make and "make install_jsregexp" or nil },
    -- スニペット集。blink_config.lua が、最初の挿入モードで LuaSnip に読み込ませる（プラグイン自体は読み込まない）
    { "honza/vim-snippets", lazy = true },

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
        { "<Leader>aq", "<Cmd>ClaudeCodeClose<CR>",       desc = "Claude: close (end session)" },
        { "<Leader>ab", "<Cmd>ClaudeCodeAdd %<CR>",       desc = "Claude: add current file" },
        { "<Leader>as", "<Cmd>ClaudeCodeSend<CR>",        desc = "Claude: send selection",  mode = "x" },
        { "<Leader>as", "<Cmd>ClaudeCodeTreeAdd<CR>",     desc = "Claude: add file",        ft = "NvimTree" },
        { "<Leader>aa", "<Cmd>ClaudeCodeDiffAccept<CR>",  desc = "Claude: accept diff" },
        { "<Leader>ad", "<Cmd>ClaudeCodeDiffDeny<CR>",    desc = "Claude: deny diff" },
      },
      opts = {
        terminal = { provider = "native" },
      },
    },

    ---------------------------------------------------------------------------
    -- filer
    ---------------------------------------------------------------------------
    {
      "nvim-tree/nvim-tree.lua",
      cmd = { "NvimTreeToggle", "NvimTreeOpen", "NvimTreeFocus", "NvimTreeFindFile", "NvimTreeFindFileToggle" },
      keys = {
        { "<C-n>",     function() require("nvim_tree").toggle() end, desc = "Toggle NvimTree at current file" },
        { "<C-b>",     function() require("nvim_tree").toggle() end, desc = "Toggle NvimTree at current file" },
        { "<Leader>n", function() require("nvim_tree").find_file() end, desc = "Focus NvimTree" },
        { "<C-e>",     function() require("nvim_tree").find_file() end, desc = "Show and focus NvimTree", mode = "n" },
        { "<Leader>d", function() require("nvim_tree").toggle() end, desc = "Toggle NvimTree at current file" },
        {
          "st",
          function()
            vim.cmd("tab split")
            require("nvim_tree").find_file()
          end,
          desc = "Open NvimTree in new tab",
        },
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
        require("overseer").setup({})
        local ok, lualine = pcall(require, "lualine")
        if ok then
          local cfg = lualine.get_config()
          table.insert(cfg.sections.lualine_x, 2, "overseer")
          lualine.setup(cfg)
        end
      end,
    },

    ---------------------------------------------------------------------------
    -- comment
    ---------------------------------------------------------------------------
    {
      "folke/todo-comments.nvim",
      dependencies = { "nvim-lua/plenary.nvim" },
      event = "User FilePost",
      cmd = { "TodoTelescope", "TodoQuickFix", "TodoLocList" },
      config = function()
        require("todo-comments").setup({
          signs = true,
          sign_priority = 8,
          merge_keywords = false,
          -- 拾う対象は、行頭（インデント可）が次のいずれかの行だけ
          --   "TODO: " / "TODO(YYYY-MM-DD): " / "- TODO: " / "- TODO(YYYY-MM-DD): " / "- [ ] "
          -- パターンは KEYWORDS を使わず直接書く（日付付きと "- [ ]" を扱うため）。
          -- highlight 側は、一致全体の外側グループが m[2]、その中の (TODO) が m[3] になる（"- [ ] " は alt のキーと一致させる）
          keywords = {
            TODO = { icon = "", color = "info", alt = { "- [ ] " } },
          },
          highlight = {
            -- バッファ内の色付けはしない（"wide" は一致の前後 1 文字まで背景色が付き、本文が読めなくなる）
            -- 一覧（Trouble / Telescope）の表示には影響しない
            before = "",
            keyword = "",
            after = "",
            pattern = [[^\s*(%(- )?(TODO)(\(\d{4}-\d{2}-\d{2}\))?:\s|- \[ \] )]],
            comments_only = false,
          },
          search = {
            -- args は既定値を丸ごと置き換えるため、既定の引数も書く
            -- .todoignore（プロジェクトルート = nvim の cwd に置く。gitignore と同じ書式）に書いた
            -- フォルダやファイルは検索から除外する。無くても動く（rg が警告を出すだけ）
            args = {
              "--color=never",
              "--no-heading",
              "--with-filename",
              "--line-number",
              "--column",
              "--ignore-file=.todoignore",
            },
            pattern = [[^\s*((- )?TODO(\(\d{4}-\d{2}-\d{2}\))?:\s|- \[ \]\s)]],
          },
        })
      end,
    },

    -- TODO をフォルダ > ファイル > 行のツリーで表示する（VS Code の todo-tree 相当）
    -- j/k で選び、<CR> でジャンプ、o でジャンプして閉じる、za で折りたたみ、q で閉じる
    {
      "folke/trouble.nvim",
      cmd = { "Trouble" },
      dependencies = { "folke/todo-comments.nvim" },
      keys = available_keys({
        { "<C-g>", "<Cmd>Trouble todo toggle<CR>", desc = "TODO tree", requires = "rg" },
      }),
      opts = {
        modes = {
          todo = {
            focus = true,
            win = { position = "right", size = { width = 60 } },
            groups = {
              { "directory" },
              { "filename", format = "{file_icon} {basename} {count}" },
            },
            sort = { "filename", "pos" },
            keys = {
              H = "fold_close_all", -- 全て閉じる
              L = "fold_open_all",  -- 全て開く
              o = "fold_toggle",    -- 現在のフォルダ/ファイルを 1 階層だけ開閉（既定の jump_close を置き換え）
              -- 既定の s（フィルタ切替）を S に移す。action は Trouble 既定のものと同じ
              s = false,
              S = {
                action = function(view)
                  local f = view:get_filter("severity")
                  local severity = ((f and f.filter.severity or 0) + 1) % 5
                  view:filter({ severity = severity }, {
                    id = "severity",
                    template = "{hl:Title}Filter:{hl} {severity}",
                    del = severity == 0,
                  })
                end,
                desc = "Toggle Severity Filter",
              },
            },
          },
        },
      },
    },

    {
      "lukas-reineke/indent-blankline.nvim",
      event = "User FilePost",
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
      init = function()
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
      event = "User FilePost",
      cmd = { "ScrollbarToggle" },
      keys = {
        { "<C-s>", "<Cmd>ScrollbarToggle<CR>", desc = "Toggle Scrollbar" },
      },
      config = function()
        require("scrollbar").setup({
          set_highlights = true,
          providers = { gitsigns = true },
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
      event = "User FilePost",
      config = function()
        require("gitsigns").setup({
          on_attach = function(buf)
            local gs = require("gitsigns")
            local function map(lhs, rhs, desc, mode)
              vim.keymap.set(mode or "n", lhs, rhs, { buffer = buf, desc = desc })
            end
            map("]h", function() gs.nav_hunk("next") end, "Git: next hunk")
            map("[h", function() gs.nav_hunk("prev") end, "Git: previous hunk")
            map("<Leader>gp", gs.preview_hunk, "Git: preview hunk")
            map("<Leader>gb", function() gs.blame_line({ full = true }) end, "Git: blame line")
            map("<Leader>gs", gs.stage_hunk, "Git: stage / unstage hunk")
            map("<Leader>gs", function() gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") }) end,
              "Git: stage selected lines", "x")
            map("<Leader>gr", gs.reset_hunk, "Git: reset hunk")
          end,
          signs = {
            add          = { text = "│" },
            change       = { text = "│" },
            delete       = { text = "_" },
            topdelete    = { text = "‾" },
            changedelete = { text = "~" },
            untracked    = { text = "┆" },
          },
        })
      end,
    },

    {
      -- sindrets/diffview.nvim の後継フォーク（モジュール名とコマンド名は同じ）
      "dlyongemallo/diffview-plus.nvim",
      version = "*",
      keys = {
        { "<Leader>gd", "<Cmd>DiffviewOpen<CR>",  desc = "Git: diff view" },
        { "<Leader>gq", "<Cmd>DiffviewClose<CR>", desc = "Git: close diff view" },
      },
      dependencies = { "nvim-lua/plenary.nvim" },
    },

    ---------------------------------------------------------------------------
    -- translate / memo / utility
    ---------------------------------------------------------------------------
    {
      "potamides/pantran.nvim",
      cond = platform.executable("curl"),
      cmd = { "Pantran", "PantranSmart", "PantranEngine" },
      keys = {
        { "<Leader>x", ":'<,'>PantranSmart<CR>", mode = "x", desc = "Translate selection" },
      },
      config = function()
        require("pantran_config").setup()
      end,
    },

    { "junegunn/vim-easy-align",    keys = { { "ga", "<Plug>(EasyAlign)", mode = "x", remap = true, desc = "EasyAlign" } } },

    {
      "nvim-mini/mini.pairs",
      event = "InsertEnter",
      config = function()
        require("mini.pairs").setup({})
      end,
    },

    -- ファイルタイプ別に決めた文字列をハイライトする（設定は lua/hipatterns_config.lua）
    {
      "nvim-mini/mini.hipatterns",
      event = "User LazyFt_markdown",
      config = function()
        require("hipatterns_config").setup()
      end,
    },

    -- CSV / TSV を桁揃えのテーブルで表示する（表示は仮想テキストで、ファイルの中身は変わらない）
    {
      "hat0uma/csvview.nvim",
      cmd = { "CsvViewEnable", "CsvViewDisable", "CsvViewToggle" },
      keys = {
        { "<Leader>v", "<Cmd>CsvViewToggle display_mode=border<CR>", ft = { "csv", "tsv" }, desc = "CSV: table view" },
      },
      opts = {
        keymaps = {
          -- フィールド単位のテキストオブジェクト
          textobject_field_inner = { "if", mode = { "o", "x" } },
          textobject_field_outer = { "af", mode = { "o", "x" } },
          -- Tab / Shift+Tab で列、Enter / Shift+Enter で行を移動する
          jump_next_field_end = { "<Tab>", mode = { "n", "v" } },
          jump_prev_field_end = { "<S-Tab>", mode = { "n", "v" } },
          jump_next_row = { "<Enter>", mode = { "n", "v" } },
          jump_prev_row = { "<S-Enter>", mode = { "n", "v" } },
        },
      },
    },

    {
      "t9md/vim-quickhl",
      keys = {
        { "<Leader>m", "<Plug>(quickhl-manual-this)", mode = { "n", "x" }, remap = true, silent = true, desc = "Quickhl mark" },
        { "<Leader>M", "<Plug>(quickhl-manual-reset)", mode = { "n", "x" }, remap = true, silent = true, desc = "Quickhl reset" },
      },
    },

    {
      "folke/flash.nvim",
      keys = {
        { "<Leader>ed", function() require("edit_config").jump_word() end, mode = { "n", "x", "o" }, desc = "Jump: word" },
        { "<Leader>ew", function() require("edit_config").jump_word() end, mode = { "n", "x", "o" }, desc = "Jump: word" },
        { "<Leader>el", function() require("edit_config").jump_line() end, mode = { "n", "x", "o" }, desc = "Jump: line" },
        { "<Leader>es", function() require("flash").jump() end,            mode = { "n", "x", "o" }, desc = "Jump: search" },
      },
      opts = {
        -- d などと組み合わせたとき、w や / と同じく移動先の文字を含めない
        jump = { inclusive = false },
        -- f / t / F / T は標準の動作のままにする
        modes = { char = { enabled = false } },
      },
    },

    {
      "tyru/open-browser.vim",
      keys = {
        {
          "<Leader>b",
          function() require("open_target").open() end,
          mode = { "n", "x" },
          silent = true,
          desc = "Open URL / file / anchor, or web search"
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
          options = {
            "-verbose",
            "-file-line-error",
            "-synctex=1",
            "-interaction=nonstopmode",
          },
        }

        vim.g.vimtex_quickfix_ignore_filters = {
          "Font Warning",
          "Underfull",
        }

        if platform.is_mac then
          vim.g.vimtex_view_method = "skim"
          vim.g.vimtex_view_skim_sync = 1
          vim.g.vimtex_view_skim_activate = 1
        elseif not platform.is_windows then
          if platform.executable("zathura") then
            vim.g.vimtex_view_method = "zathura"
          elseif platform.executable("evince") then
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
      event = { "InsertEnter", "User LazyFt_html", "User LazyFt_markdown", "User LazyFt_vue" },
      init = function()
        vim.g.user_emmet_leader_key = ",,"
      end,
    },

    {
      -- 箇条書きの自動継続、Tab / Shift+Tab によるネスト変更など。Neovim 0.11 以降が必要。
      -- 既存の buffer-local マップがあると <CR> / <Tab> を登録しないため、直前に blink.cmp のマップを外す。
      -- setup() も FileType を使うので、autocmd は setup() より先に登録する。
      "YousefHadder/markdown-plus.nvim",
      event = "User LazyFt_markdown",
      config = function()
        local release = require("blink_config").release_keymaps
        -- markdown-plus の O（箇条書きを上に追加）を使わず、mapping.lua の O（空行を上に追加）を維持する。
        -- 既存の buffer-local マップがあるとプラグインは既定キーを登録しないので、先に同じ処理を張る。
        local function keep_blank_line_above(buf)
          local global_O = vim.fn.maparg("O", "n", false, true)
          if global_O.callback then
            vim.keymap.set("n", "O", global_O.callback, { buffer = buf, desc = global_O.desc })
          end
        end
        -- markdown-plus の Tab は上の項目の本文位置（"- " なら 2、"1. " なら 3）にそろえ、幅を設定できない。
        -- 箇条書きの行では標準の <C-t> を使い、shiftwidth 単位で字下げする。
        local function indent_by_shiftwidth(buf)
          vim.keymap.set("i", "<Tab>", function()
            local line = vim.api.nvim_get_current_line()
            for _, marker in ipairs({ "[-+*]", "%d+[.)]", "%a[.)]" }) do
              if line:match("^%s*" .. marker .. "%s") then return "<C-t>" end
            end
            return "<Tab>"
          end, { buffer = buf, expr = true, desc = "Indent list item by shiftwidth" })
        end
        vim.api.nvim_create_autocmd("FileType", {
          group = vim.api.nvim_create_augroup("markdown_plus_keymaps", { clear = true }),
          pattern = "markdown",
          callback = function(args)
            release(args.buf)
            keep_blank_line_above(args.buf)
            indent_by_shiftwidth(args.buf)
          end,
        })
        if vim.bo.filetype == "markdown" then
          local buf = vim.api.nvim_get_current_buf()
          release(buf)
          keep_blank_line_above(buf)
          indent_by_shiftwidth(buf)
        end
        require("markdown-plus").setup({})
      end,
    },

    {
      "iamcco/markdown-preview.nvim",
      cond = platform.executable("node"),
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
          disable_sync_scroll = 1, -- バッファの移動にプレビューのスクロールを追従させない
          hide_yaml_meta = 1,
          sequence_diagrams = {},
          flowchart_diagrams = {},
          content_editable = false,
          disable_filename = 1,
          toc = {},
        }
      end,
      config = function()
        -- ロード前に BufEnter が終わるため、現在のバッファにコマンドを作る。
        vim.api.nvim_exec_autocmds("BufEnter", {
          group = "mkdp_init",
          buffer = vim.api.nvim_get_current_buf(),
          modeline = false,
        })
      end,
      -- WSL では cmd.exe でブラウザを開く。init.lua が /mnt/* を PATH から除くため、cmd.exe を PATH の通った場所（~/.local/bin など）に置く。
    },

    {
      -- クリップボードの画像を貼り付ける。Linux / WSL では xclip か wl-paste が必要（Windows は PowerShell を使う）
      "HakonHarnes/img-clip.nvim",
      cond = platform.is_windows or platform.is_mac
          or platform.executable("xclip") or platform.executable("wl-paste"),
      cmd = { "PasteImage", "ImgClipDebug", "ImgClipConfig" },
      keys = {
        { "<C-p>", "<Cmd>PasteImage<CR>", desc = "Paste image from clipboard" },
      },
      opts = function()
        return require("img_clip").opts()
      end,
    },

    ---------------------------------------------------------------------------
    -- 囲み文字 / テキストオブジェクト
    ---------------------------------------------------------------------------
    {
      "nvim-mini/mini.surround",
      keys = {
        { "sa", mode = { "n", "x" }, desc = "Surround add" },
        { "sd", mode = { "n", "x" }, desc = "Surround delete" },
        { "sr", mode = { "n", "x" }, desc = "Surround replace" },
      },
      config = function()
        require("edit_config").surround()
      end,
    },

    {
      "nvim-mini/mini.ai",
      event = "VeryLazy",
      config = function()
        require("edit_config").textobjects()
      end,
    },

    {
      "fuenor/jpmoveword.vim",
      -- キー登録は VimEnter 限定なので、遅延ロード用のキーを直接指定する。
      keys = {
        { "w", "<Plug>EolMove_w", mode = "n", remap = true, silent = true, desc = "行末を考慮して次の単語へ" },
        { "b", "<Plug>EolMove_b", mode = "n", remap = true, silent = true, desc = "行末を考慮して前の単語へ" },
        { "e", "<Plug>EolMove_e", mode = "n", remap = true, silent = true, desc = "行末を考慮して単語末へ" },
        { "W", "<Plug>JpMove_nW", mode = "n", remap = true, silent = true, desc = "次の日本語単語へ" },
        { "W", "<Plug>JpMove_oW", mode = "o", remap = true, silent = true, desc = "次の日本語単語まで選択" },
        { "W", "<Plug>JpMove_xW", mode = "x", remap = true, silent = true, desc = "次の日本語単語まで選択" },
        { "B", "<Plug>JpMove_nB", mode = "n", remap = true, silent = true, desc = "前の日本語単語へ" },
        { "B", "<Plug>JpMove_oB", mode = "o", remap = true, silent = true, desc = "前の日本語単語まで選択" },
        { "B", "<Plug>JpMove_xB", mode = "x", remap = true, silent = true, desc = "前の日本語単語まで選択" },
        { "E", "<Plug>JpMove_nE", mode = "n", remap = true, silent = true, desc = "日本語単語末へ" },
        { "E", "<Plug>JpMove_oE", mode = "o", remap = true, silent = true, desc = "日本語単語末まで選択" },
        { "E", "<Plug>JpMove_xE", mode = "x", remap = true, silent = true, desc = "日本語単語末まで選択" },
        { "iW", "<Plug>JpTextObjctIon", mode = "o", remap = true, silent = true, desc = "日本語単語の内側" },
        { "iW", "<Plug>JpTextObjctIxn", mode = "x", remap = true, silent = true, desc = "日本語単語の内側" },
        { "aW", "<Plug>JpTextObjctAon", mode = "o", remap = true, silent = true, desc = "日本語単語全体" },
        { "aW", "<Plug>JpTextObjctAxn", mode = "x", remap = true, silent = true, desc = "日本語単語全体" },
      },
    },
  },
  {
    ui = { border = "single" },
    rocks = { enabled = false },
    -- 設定ファイルの変更監視は使わない（再読み込みは <Leader>r で再起動する）
    change_detection = { enabled = false },
    ---------------------------------------------------------------------------
    -- runtime標準pluginの無効化
    ---------------------------------------------------------------------------
    performance = {
      rtp = {
        disabled_plugins = {
          "gzip",
          "tarPlugin",
          "zipPlugin",
          "tutor",
          "netrwPlugin",
          "matchit",
          "rplugin",
          "tohtml",
          "spellfile",
        },
      },
    },
  })
