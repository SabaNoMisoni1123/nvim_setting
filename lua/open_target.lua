-- lua/open_target.lua
-- カーソル下（または選択範囲）の内容に応じて開き方を変える。
--   URL -> ブラウザ、ファイル -> バッファ（存在しなければ作成）、Markdown のリンク -> 見出し・アンカーへ移動
--   どれでもなければ open-browser.vim の Web 検索

local M = {}

-- パターンに一致する範囲のうち、カーソル位置を含むものを返す
local function match_at_cursor(line, pattern)
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1
  local init = 1
  while true do
    local found = { line:find(pattern, init) }
    local s, e = found[1], found[2]
    if not s then
      return nil
    end
    if col >= s and col <= e then
      return line:sub(s, e), unpack(found, 3)
    end
    init = e + 1
  end
end

-- リンク先から前後の空白、<>、タイトル（"..."）を取り除く
local function clean_destination(dest)
  dest = vim.trim(dest)
  return dest:match("^<(.-)>") or dest:match([[^(.-)%s+["'].*["']$]]) or dest
end

-- [text](dest)、[text][ref]、[ref]: dest の形のリンク先を返す
local function markdown_link(line)
  local _, dest = match_at_cursor(line, "!?%[[^%]]*%](%b())")
  if dest then
    return clean_destination(dest:sub(2, -2))
  end

  local definition = line:match("^%s*%[[^%]]+%]:%s*(.+)$")
  if definition then
    return clean_destination(definition)
  end

  local _, text, ref = match_at_cursor(line, "%[([^%]]*)%]%[([^%]]*)%]")
  if not text then
    return nil
  end
  ref = vim.fn.tolower(ref ~= "" and ref or text)
  for _, l in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    local name, value = l:match("^%s*%[([^%]]+)%]:%s*(.+)$")
    if name and vim.fn.tolower(name) == ref then
      return clean_destination(value)
    end
  end
end

-- 本文中の URL。日本語の文が続いても混ざらないように、ASCII の文字だけを対象にする
local function url_at_cursor(line)
  local url = match_at_cursor(line, "%a[%w+.-]*://[%w%-._~:/?#%[%]@!$&'()*+,;=%%]+")
  if not url then
    return nil
  end
  url = url:gsub("[.,;:!?']+$", "")
  -- "(https://example.com)" の閉じ括弧は URL に含めない
  while url:sub(-1) == ")" and select(2, url:gsub("%(", "")) < select(2, url:gsub("%)", "")) do
    url = url:sub(1, -2)
  end
  return url
end

-- 見出しの文字列を GitHub と同じ形式のアンカー名にする
local function slugify(text)
  text = text:gsub("!?%[([^%]]*)%]%b()", "%1"):gsub("<[^>]+>", ""):gsub("[`*~]", "")
  local chars = {}
  for _, char in ipairs(vim.fn.split(vim.fn.tolower(vim.trim(text)), "\\zs")) do
    local class = vim.fn.charclass(char)
    if char == " " or char == "-" then
      chars[#chars + 1] = "-"
    elseif char == "_" or (class >= 2 and class ~= 3) then -- 1 は記号、3 は絵文字
      chars[#chars + 1] = char
    end
  end
  return table.concat(chars)
end

-- 現在のバッファから、アンカーに対応する行番号を探す
local function find_anchor(anchor)
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local wanted = vim.fn.tolower(anchor)
  local seen = {}
  local fence

  for i, line in ipairs(lines) do
    local mark = line:match("^%s*(```)") or line:match("^%s*(~~~)")
    if mark then
      if not fence then
        fence = mark
      elseif fence == mark then
        fence = nil
      end
    elseif not fence then
      -- HTML のアンカー: <a id="x">、<a name="x"> など
      for tag in line:gmatch("<%a[^>]*>") do
        for attr, value in tag:gmatch("%s(%a+)%s*=%s*[\"']([^\"']*)[\"']") do
          if (attr == "id" or attr == "name") and value == anchor then
            return i
          end
        end
      end

      local heading = line:match("^ ? ? ?#+%s+(.-)%s*$")
      if heading then
        heading = heading:gsub("%s+#+$", "")
      elseif line:match("%S") and lines[i + 1] and (lines[i + 1]:match("^=+%s*$") or lines[i + 1]:match("^%-%-%-+%s*$")) then
        heading = vim.trim(line)
      end

      if heading then
        local title, id = heading:match("^(.-)%s*{#([^}]+)}$")
        heading = title or heading
        local slug = slugify(heading)
        -- 同じ名前の見出しは、2 つ目から -1、-2 が付く
        local count = seen[slug]
        seen[slug] = (count or 0) + 1
        if count then
          slug = slug .. "-" .. count
        end
        if id == anchor or slug == wanted or vim.fn.tolower(heading) == wanted then
          return i
        end
      end
    end
  end
end

local function jump_to_anchor(anchor)
  local row = find_anchor(vim.uri_decode(anchor))
  if not row then
    vim.notify("見出し・アンカーが見つかりません: #" .. anchor, vim.log.levels.WARN)
    return
  end
  vim.cmd("normal! m'") -- <C-o> で戻れるようにする
  vim.api.nvim_win_set_cursor(0, { row, 0 })
  vim.cmd("normal! zvzt")
end

-- 実在するパスを返す。相対パスは、編集中のファイルの場所、作業フォルダの順に探す。
-- Markdown では、記述方法によらず編集中のファイルの場所だけを基準にする（無名バッファを除く）
local function resolve_path(path)
  path = vim.fs.normalize(path)
  local candidates = { path }
  if not (path:match("^/") or path:match("^%a:/")) then
    candidates = {}
    local name = vim.api.nvim_buf_get_name(0)
    if name ~= "" then
      candidates[1] = vim.fs.joinpath(vim.fs.dirname(name), path)
    end
    if name == "" or vim.bo.filetype ~= "markdown" then
      candidates[#candidates + 1] = vim.fs.joinpath(vim.fn.getcwd(), path)
    end
  end

  for _, candidate in ipairs(candidates) do
    local stat = vim.uv.fs_stat(candidate)
    -- "lua" のような単語は Web 検索に回すため、フォルダは区切り文字を含む場合だけ対象にする
    if stat and (stat.type == "file" or path:find("/", 1, true)) then
      return vim.fs.normalize(candidate)
    end
  end
end

local function edit(path, anchor)
  if vim.fn.mode() ~= "n" then
    vim.cmd("normal! " .. vim.keycode("<Esc>"))
  end
  if path ~= vim.fs.normalize(vim.api.nvim_buf_get_name(0)) then
    vim.cmd.edit(vim.fn.fnameescape(path))
  end
  if anchor and anchor ~= "" then
    jump_to_anchor(anchor)
  end
end

-- 存在しないパスを作成して、そのパスを返す。作成しない場合は nil
local function create_file(target, is_link)
  local path = vim.fs.normalize(is_link and vim.uri_decode(target) or target)
  if path:match("/$") or path:match("^%a[%w+.-]+:") then
    return nil
  end
  -- 本文中の単語は、ファイル名らしい拡張子がある場合だけ作る。".com" とドメイン名は除く
  if not is_link then
    local ext = path:match("[^/]%.(%w+)$")
    if not ext or ext == "com" or path:match("^www%.") or not vim.filetype.match({ filename = path }) then
      return nil
    end
  end

  if not (path:match("^/") or path:match("^%a:/")) then
    local name = vim.api.nvim_buf_get_name(0)
    local base = name ~= "" and vim.fs.dirname(name) or vim.fn.getcwd()
    path = vim.fs.normalize(vim.fs.joinpath(base, path))
  end
  -- フォルダが既にある場合は、上書きしない
  if vim.uv.fs_stat(path) then
    return nil
  end

  local ok, err = pcall(function()
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    assert(vim.fn.writefile({}, path) == 0, "書き込みに失敗しました")
  end)
  if not ok then
    vim.notify("ファイルを作成できません: " .. path .. "\n" .. err, vim.log.levels.ERROR)
    return nil
  end
  vim.notify("作成しました: " .. path)
  return path
end

-- target を開けた場合は true を返す
local function open(target, is_link)
  if target == "" then
    return false
  end

  if target:match("^file://") then
    local uri, anchor = target:match("^([^#]*)#?(.*)$")
    edit(vim.fs.normalize(vim.uri_to_fname(uri)), anchor)
    return true
  end

  -- "C:" のドライブ名と区別するため、スキームは 2 文字以上とする
  if target:match("^%a[%w+.-]+://") or target:match("^mailto:") then
    local _, err = vim.ui.open(target)
    if err then
      vim.notify(err, vim.log.levels.ERROR)
    end
    return true
  end

  -- 名前に # を含むファイルがあるので、まず全体をパスとして試す
  local path = resolve_path(target) or resolve_path(vim.uri_decode(target))
  if path then
    edit(path)
    return true
  end

  local file, anchor = target:match("^([^#]*)#(.*)$")
  if file == "" then
    if vim.bo.filetype ~= "markdown" or anchor == "" then
      return false
    end
    edit(vim.fs.normalize(vim.api.nvim_buf_get_name(0)), anchor)
    return true
  end
  if file then
    path = resolve_path(file) or resolve_path(vim.uri_decode(file))
    if path then
      edit(path, anchor)
      return true
    end
  end

  path = create_file(file or target, is_link)
  if path then
    edit(path)
    return true
  end
  return false
end

local function target_under_cursor()
  if vim.fn.mode() ~= "n" then
    local region = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })
    return #region == 1 and vim.trim(region[1]) or ""
  end

  local line = vim.api.nvim_get_current_line()
  if vim.bo.filetype == "markdown" then
    local dest = markdown_link(line)
    if dest then
      return dest, true
    end
  end
  local url = url_at_cursor(line)
  if url then
    return url
  end
  -- <cfile> は行内の後ろにある名前も拾うので、空白の上では何もしない（誤って作らないように）
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1
  if line:sub(col, col):match("^%s?$") then
    return ""
  end
  return vim.fn.expand("<cfile>")
end

function M.open()
  if not open(target_under_cursor()) then
    vim.api.nvim_feedkeys(vim.keycode("<Plug>(openbrowser-smart-search)"), "m", false)
  end
end

return M
