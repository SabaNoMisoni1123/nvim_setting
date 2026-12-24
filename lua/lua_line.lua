-- lua/lua_line.lua

local mode_map  = {}
mode_map['n']   = ''
mode_map['no']  = ''
mode_map['nov'] = ''
mode_map['noV'] = ''
mode_map['no'] = ''
mode_map['niI'] = ''
mode_map['niR'] = ''
mode_map['niV'] = ''
mode_map['nt']  = ''
mode_map['v']   = ''
mode_map['vs']  = ''
mode_map['V']   = ''
mode_map['Vs']  = ''
mode_map['']   = ''
mode_map['s']  = ''
mode_map['s']   = ''
mode_map['S']   = ''
mode_map['']   = ''
mode_map['i']   = ''
mode_map['ic']  = ''
mode_map['ix']  = ''
mode_map['R']   = ''
mode_map['Rc']  = ''
mode_map['Rx']  = ''
mode_map['Rv']  = ''
mode_map['rvc'] = ''
mode_map['Rvx'] = ''
mode_map['c']   = ''
mode_map['cv']  = ''
mode_map['ce']  = ''
mode_map['r']   = ''
mode_map['!']   = ''
mode_map['t']   = ''

-- ---- small helpers (no plugin) ----
local function is_not_empty(s) return s ~= nil and s ~= '' end

-- LSP client names for current buffer
local function lsp_names()
  local bufnr = vim.api.nvim_get_current_buf()
  local clients = vim.lsp.get_clients({ bufnr = bufnr })
  if not clients or vim.tbl_isempty(clients) then return '' end
  local names = {}
  for _, c in ipairs(clients) do
    if c and is_not_empty(c.name) then
      names[#names + 1] = c.name
    end
  end
  if #names == 0 then return '' end
  return ' ' .. table.concat(names, ',')
end

-- macro recording indicator
local function macro_recording()
  local reg = vim.fn.reg_recording()
  if reg == '' then return '' end
  return ' @' .. reg
end

-- 文字数（空白・改行を除く）。文章系のファイルだけ数え、changedtick で結果を使い回す
local charcount_fts = { markdown = true, text = true, tex = true, plaintex = true, rst = true }
local charcount_cache = {}
local function char_count()
  local buf = vim.api.nvim_get_current_buf()
  local mode = vim.fn.mode()
  -- ビジュアルモードでは選択範囲の文字数（改行を含む）
  if mode == 'v' or mode == 'V' or mode == '\22' then
    return ('選択 %d字'):format(vim.fn.wordcount().visual_chars or 0)
  end
  local tick = vim.b[buf].changedtick
  local cached = charcount_cache[buf]
  if cached and cached.tick == tick then return cached.text end

  local text = ''
  -- 巨大なファイルは数えない
  if vim.api.nvim_buf_line_count(buf) <= 20000 then
    local total = 0
    for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
      line = line:gsub('%s', ''):gsub('　', '')
      total = total + vim.fn.strchars(line)
    end
    text = ('%d字'):format(total)
  end
  charcount_cache[buf] = { tick = tick, text = text }
  return text
end

-- project root (no project.nvim require; uses similar patterns)
local root_patterns = { ".git", "package.json", ".textlintrc.js", ".textlintrc", "pyproject.toml", "Makefile",
  "README.md" }
local function project_root()
  local bufname = vim.api.nvim_buf_get_name(0)
  if bufname == '' then return '' end
  local dir = vim.fs.dirname(bufname)
  if not dir then return '' end

  local found = vim.fs.find(root_patterns, { path = dir, upward = true, stop = vim.uv.os_homedir() })
  if not found or #found == 0 then return '' end

  local root = vim.fs.dirname(found[1])
  if not root or root == '' then return '' end
  return ' ' .. vim.fs.basename(root)
end

-- 上部のタブ 1 つ分に、そのタブページの画面に出ている全ファイル名を並べる（tabs の fmt）
local function tab_files(_, tab)
  local names, seen = {}, {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab.tabId)) do
    local buf = vim.api.nvim_win_get_buf(win)
    local buftype = vim.bo[buf].buftype
    -- ポップアップ、quickfix、入力欄は除く。同じファイルを分割して開いた場合は 1 つにまとめる
    if vim.api.nvim_win_get_config(win).relative == '' and buftype ~= 'quickfix' and buftype ~= 'prompt' and not seen[buf] then
      seen[buf] = true
      local path = vim.api.nvim_buf_get_name(buf)
      local name = vim.fn.fnamemodify(path, ':t')
      if vim.bo[buf].filetype == 'NvimTree' then
        name = 'Tree'
      elseif buftype == 'terminal' then
        name = 'terminal'
      elseif name == '' then
        name = '[No Name]'
      end
      local ok, devicons = pcall(require, 'nvim-web-devicons')
      local icon = ok and devicons.get_icon(name, vim.fn.fnamemodify(name, ':e'))
      if icon then name = icon .. ' ' .. name end
      if vim.bo[buf].modified then name = name .. ' ●' end
      names[#names + 1] = name:gsub('%%', '%%%%') -- ステータス行の書式として解釈させない
    end
  end
  -- lualine は表示中のタブの前後に区切りを描かないため、2 つ目以降の先頭に付ける
  return (tab.tabnr > 1 and '│ ' or '') .. table.concat(names, '  ')
end

-- gitsigns (no require; shows only when gitsigns already populated buffer vars)
local function gitsigns_status()
  local d = vim.b.gitsigns_status_dict
  if type(d) ~= "table" then return '' end
  local parts = {}
  if (d.added or 0) > 0 then parts[#parts + 1] = ('+%d'):format(d.added) end
  if (d.changed or 0) > 0 then parts[#parts + 1] = ('~%d'):format(d.changed) end
  if (d.removed or 0) > 0 then parts[#parts + 1] = ('-%d'):format(d.removed) end
  if #parts == 0 then return '' end
  return ' ' .. table.concat(parts, ' ')
end

-- vimtex (safe: only call on tex buffers)
local function vimtex_status()
  if vim.bo.filetype ~= 'tex' then return '' end
  if vim.fn.exists('*vimtex#statusline') ~= 1 then return '' end
  local ok, s = pcall(vim.fn['vimtex#statusline'])
  if not ok or not is_not_empty(s) then return '' end
  return ' ' .. s
end

require('lualine').setup {
  options = {
    icons_enabled = true,
    theme = 'auto',
    component_separators = { left = '│', right = '│' },
    section_separators = { left = '', right = '' },
    always_divide_middle = true,
    globalstatus = true,
    refresh = {
      statusline = 500,
      tabline = 500,
      winbar = 500,
    }
  },
  sections = {
    lualine_a = { function() return mode_map[vim.api.nvim_get_mode()["mode"]] or '' end },
    lualine_b = {
      'branch',
      { gitsigns_status, cond = function() return type(vim.b.gitsigns_status_dict) == "table" end },
      {
        'diagnostics',
        symbols = { error = '', warn = '', info = '', hint = '' },
      },
    },
    lualine_c = {
      {
        'filename',
        path = 1, -- 0:tail 1:relative 2:absolute 3:absolute
        shorting_target = 40,
        symbols = { modified = ' ●', readonly = ' ', unnamed = '[No Name]' },
      }
    },
    lualine_x = {
      { 'filetype',      icon_only = true },
      -- overseer は読み込まれたときに plugins.lua の config が追加する。
      { vimtex_status,   cond = function() return vim.bo.filetype == 'tex' end },
      { macro_recording, cond = function() return vim.fn.reg_recording() ~= '' end },
      { char_count,      cond = function() return charcount_fts[vim.bo.filetype] == true end },
      { lsp_names,       cond = function() return #vim.lsp.get_clients({ bufnr = 0 }) > 0 end },
      -- 文字コードと改行コードは、UTF-8 / unix でないときだけ出す
      { 'encoding',      cond = function() return vim.bo.fileencoding ~= '' and vim.bo.fileencoding ~= 'utf-8' end },
      { 'fileformat',    cond = function() return vim.bo.fileformat ~= 'unix' end },
    },
    lualine_y = { 'progress' },
    lualine_z = { 'location' }
  },
  inactive_sections = {
    lualine_a = {},
    lualine_b = {},
    lualine_c = { 'filename' },
    lualine_x = { 'location' },
    lualine_y = {},
    lualine_z = {}
  },
  tabline = {
    lualine_a = {
      {
        'tabs', -- タブページごとに区切って並べる
        mode = 1,
        max_length = function() return vim.o.columns - 30 end,
        show_modified_status = false, -- 未保存の印は、ファイルごとに fmt で付ける
        fmt = tab_files,
      },
    },
    lualine_b = {},
    lualine_c = {},
    lualine_x = {},
    lualine_y = { project_root },
    lualine_z = {},
  },
}
