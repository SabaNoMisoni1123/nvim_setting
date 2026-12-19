-- lua/edit_config.lua
-- 編集操作（囲み文字、テキストオブジェクト、ラベルジャンプ）の設定

local M = {}

-- 囲み文字 ------------------------------------------------------------
-- sdd / srr の対象。カーソルを囲む最も内側の括弧か引用符を選ぶ。
local any_block = {
  input = {
    { "%b()", "%b[]", "%b{}", "%b<>", '"[^"]*"', "'[^']*'", "`[^`]*`" },
    "^.().*().$",
  },
}

-- 左括弧でも内側に空白を入れない（mini.surround の既定では空白が入る）
local function tight(left, right)
  return {
    input = { "%b" .. left .. right, "^.().*().$" },
    output = { left = left, right = right },
  }
end

function M.surround()
  require("mini.surround").setup({
    custom_surroundings = {
      ["("] = tight("(", ")"),
      ["["] = tight("[", "]"),
      ["{"] = tight("{", "}"),
      ["<"] = tight("<", ">"),
      d = any_block,
      r = any_block,
    },
    mappings = {
      add = "sa",
      delete = "sd",
      replace = "sr",
      -- sh はウィンドウ移動に使う
      find = "",
      find_left = "",
      highlight = "",
    },
  })
  -- 選択範囲からも使えるようにする（選択の終端を囲む文字が対象）
  vim.keymap.set("x", "sd", "<Esc>sdd", { remap = true, silent = true, desc = "Surround delete" })
  vim.keymap.set("x", "sr", "<Esc>srr", { remap = true, silent = true, desc = "Surround replace" })
end

-- テキストオブジェクト --------------------------------------------------
-- af{文字} / if{文字}: 同じ文字で挟まれた範囲
local function between()
  local ok, char = pcall(vim.fn.getcharstr)
  if not ok or char == "\27" then
    return nil
  end
  char = vim.pesc(char)
  return { char .. "().-()" .. char }
end

-- av / iv: バッファ全体（iv は前後の空行を除く）
local function entire(ai_type)
  local first, last = 1, vim.fn.line("$")
  if ai_type == "i" then
    first = vim.fn.nextnonblank(1)
    last = vim.fn.prevnonblank(last)
    if first == 0 then
      return nil
    end
  end
  return {
    from = { line = first, col = 1 },
    to = { line = last, col = math.max(vim.fn.col({ last, "$" }) - 1, 1) },
    vis_mode = "V",
  }
end

function M.textobjects()
  local gen_spec = require("mini.ai").gen_spec
  require("mini.ai").setup({
    custom_textobjects = {
      f = between,
      v = entire,
      F = gen_spec.function_call(),
    },
    mappings = {
      -- an / in は Neovim 標準の構文ノード選択に使う（treesitter_config.lua）
      around_next = "",
      inside_next = "",
      around_last = "",
      inside_last = "",
    },
  })
end

-- ラベルジャンプ --------------------------------------------------------
function M.jump_word()
  require("flash").jump({
    search = { mode = "search", max_length = 0 },
    label = { after = { 0, 0 } },
    pattern = [[\<\k]],
  })
end

function M.jump_line()
  require("flash").jump({
    search = { mode = "search", max_length = 0 },
    label = { after = { 0, 0 } },
    pattern = "^",
  })
end

return M
