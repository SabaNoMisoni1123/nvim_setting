-- lua/nvim_tree.lua

local platform = require("platform")

local M = {}

-- 現在のファイルにカーソルを合わせてツリーを開き、必要ならルートを移す（:NvimTreeFindFile! 相当）。
-- Windows ではバッファ名に / が残ることがあり、nvim-tree がルートの判定に失敗して
-- ファイルの親フォルダを起点にするため、区切りを \ にそろえて渡す
function M.find_file()
  local path = vim.api.nvim_buf_get_name(0)
  if platform.is_windows then
    path = path:gsub("/", "\\")
  end
  require("nvim-tree.api").tree.find_file({ buf = path, open = true, focus = true, update_root = true })
end

-- :NvimTreeFindFileToggle! 相当
function M.toggle()
  local tree = require("nvim-tree.api").tree
  if tree.is_visible() then
    tree.close()
  else
    M.find_file()
  end
end

-- カーソル位置のディレクトリ（ファイルなら親ディレクトリ）を OS のファイラーで開く
local function open_in_file_manager()
  local node = require("nvim-tree.api").tree.get_node_under_cursor()
  if not node or not node.absolute_path then
    return
  end
  local dir = node.absolute_path
  if vim.fn.isdirectory(dir) == 0 then
    dir = vim.fs.dirname(dir)
  end
  if platform.is_windows then
    -- vim.ui.open / vim.system は子プロセスを非表示指定で起動し、explorer.exe のウィンドウも
    -- 見えなくなる。非表示指定のない vim.uv.spawn で起動する。
    -- 引数はカンマを区切りと解釈されないよう引用符で囲み、そのまま渡す
    local handle
    handle = vim.uv.spawn("explorer.exe", {
      args = { '"' .. dir:gsub("/", "\\") .. '"' },
      verbatim = true,
      detached = true,
    }, function() handle:close() end)
    if not handle then
      vim.notify("explorer.exe を起動できませんでした", vim.log.levels.ERROR)
    end
    return
  end
  local _, err = vim.ui.open(dir)
  if err then
    vim.notify(err, vim.log.levels.ERROR)
  end
end

local function my_on_attach(bufnr)
  local api = require('nvim-tree.api')
  local function opts(desc)
    return { desc = 'nvim-tree: ' .. desc, buffer = bufnr, silent = true, nowait = true }
  end

  vim.keymap.set('n', '<CR>', api.node.open.edit, opts('Open'))
  vim.keymap.set('n', 'o', api.node.open.edit, opts('Open'))
  vim.keymap.set('n', 'O', api.node.run.system, opts('Run System'))
  vim.keymap.set('n', '<2-LeftMouse>', api.node.open.edit, opts('Open'))
  vim.keymap.set('n', 'h', api.node.navigate.parent_close, opts('Close Parent'))
  vim.keymap.set('n', 'H', api.tree.collapse_all, opts('Collapse All'))
  vim.keymap.set('n', 'l', api.node.open.edit, opts('Expand or Open'))
  vim.keymap.set('n', '.', api.filter.dotfiles.toggle, opts('Toggle Dotfiles'))
  vim.keymap.set('n', '<C-s>', api.node.open.horizontal, opts('Open: Horizontal Split'))
  vim.keymap.set('n', '<C-v>', api.node.open.vertical, opts('Open: Vertical Split'))
  vim.keymap.set('n', '<C-t>', api.node.open.tab, opts('Open: New Tab'))
  vim.keymap.set('n', 'K', api.fs.create, opts('Create'))
  vim.keymap.set('n', 'N', api.fs.create, opts('Create'))
  vim.keymap.set('n', '<C-n>', api.fs.create, opts('Create'))
  vim.keymap.set('n', 'x', api.node.run.system, opts('Run System'))
  vim.keymap.set('n', 'P', api.fs.paste, opts('Paste'))
  vim.keymap.set('n', 'p', api.node.open.preview, opts('Open Preview'))
  vim.keymap.set('n', 'r', api.fs.rename, opts('Rename'))
  vim.keymap.set('n', 'yy', api.fs.copy.relative_path, opts('Copy Relative Path'))
  vim.keymap.set('n', 'Y', api.fs.copy.absolute_path, opts('Copy Absolute Path'))
  vim.keymap.set('n', '<C-y>', api.fs.copy.node, opts('Copy file'))
  vim.keymap.set('n', '<C-p>', api.fs.paste, opts('Paste file'))
  vim.keymap.set('n', '<C-x>', api.fs.cut, opts('Cut file'))
  vim.keymap.set('n', 'dd', api.fs.remove, opts('Delete'))
  vim.keymap.set('n', 'q', api.tree.close, opts('Close'))
  if platform.has_file_manager() then
    vim.keymap.set('n', 'e', open_in_file_manager, opts('Open in File Manager'))
  end
end

-- 登録プロジェクトのフォルダ一覧。ツリーのルート候補にする（入れ子は内側を優先）
local function project_dirs()
  local dirs = {}
  for _, pattern in ipairs(require("project_config").projects()) do
    for _, dir in ipairs(vim.fn.glob(vim.fs.normalize(pattern), true, true)) do
      if vim.fn.isdirectory(dir) == 1 then
        dirs[#dirs + 1] = vim.uv.fs_realpath(dir)
      end
    end
  end
  table.sort(dirs, function(a, b) return #a > #b end)
  return dirs
end

require 'nvim-tree'.setup {
  on_attach = my_on_attach,
  -- neovim-project がプロジェクトを開くときの :cd にツリーのルートを追従させる
  sync_root_with_cwd = true,
  -- update_root を指定して開くと、作業フォルダ外のファイルはプロジェクトルートを起点にする
  root_dirs = project_dirs(),
  sort = {
    -- ファイルは拡張子（最後の1つ）ごとにまとめ、その中を名前順にする
    sorter = "suffix",
  },
  actions = {
    change_dir = {
      -- ツリーのルート変更で、ウィンドウの作業フォルダを変えない
      enable = false,
    },
  },
  view = {
    number = false,
    relativenumber = false,
    signcolumn = "no"
  },
  git = {
    ignore = false,
    -- 大きなリポジトリでも Git のマークが無効にならないようにする（既定は 400ms）
    timeout = 2000,
  },
  renderer = {
    -- 先頭の .. 行からルートより上へ移動しないように、行ごと表示しない
    root_folder_label = false,
    -- Git の状態に応じて、ファイル名とフォルダ名に色を付ける
    highlight_git = "name",
    icons = {
      git_placement = "after"
    },
    indent_markers = {
      enable = true,
    },
  }
}

-- Git の色を、バッファ左端の gitsigns の表示にそろえる
do
  local function set_git_colors()
    local links = {
      New = "GitSignsAdd",
      Staged = "GitSignsAdd",
      Dirty = "GitSignsChange",
      Renamed = "GitSignsChange",
      Deleted = "GitSignsDelete",
      Merge = "GitSignsDelete",
    }
    for status, target in pairs(links) do
      for _, group in ipairs({ "NvimTreeGit" .. status .. "Icon", "NvimTreeGitFile" .. status .. "HL", "NvimTreeGitFolder" .. status .. "HL" }) do
        vim.api.nvim_set_hl(0, group, { link = target })
      end
    end
  end

  set_git_colors()
  -- :colorscheme はハイライトを消すため、設定し直す
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("nvim_tree_git_colors", { clear = true }),
    callback = set_git_colors,
  })
end

-- ツリーでファイル名を変えたら、LSP にも伝えて import などの参照先を更新する
do
  local events = require("nvim-tree.api").events
  events.subscribe(events.Event.NodeRenamed, function(data)
    require("snacks").rename.on_rename_file(data.old_name, data.new_name)
  end)
end

return M
