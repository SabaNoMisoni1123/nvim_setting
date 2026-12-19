-- lua/blink_words.lua
-- blink.cmp 用の補完ソース。opts.kind で英単語辞書（look）と mocword を切り替える。

local M = {}
M.__index = M

local platform = require("platform")
local dictionary = nil

function M.new(opts)
  return setmetatable({ kind = opts.kind }, M)
end

function M:enabled()
  if self.kind == "mocword" then return platform.executable("mocword") end
  return self.kind == "look" and (platform.executable("look") or vim.fn.filereadable("/usr/share/dict/words") == 1)
end

function M:get_trigger_characters()
  return self.kind == "mocword" and { " " } or {}
end

local function convert_case(query, word)
  local result = {}
  for i = 1, #word do
    local char = word:sub(i, i)
    local typed = query:sub(i, i)
    if typed:match("%u") then
      char = char:upper()
    elseif typed:match("%l") then
      char = char:lower()
    end
    result[#result + 1] = char
  end
  local converted = table.concat(result)
  if #query > 1 and query:match("^%u+$") then return converted:upper() end
  return converted
end

local max_words = 50

local function response(ctx, words, query, mocword)
  local items, seen, truncated = {}, {}, false
  local start_col = mocword and ctx.bounds.start_col - 1 or ctx.cursor[2] - #query
  local range = {
    start = { line = ctx.cursor[1] - 1, character = start_col },
    ["end"] = { line = ctx.cursor[1] - 1, character = ctx.cursor[2] },
  }
  for _, word in ipairs(words) do
    if #items >= max_words then
      truncated = true
      break
    end
    if word ~= "" and (mocword or word:sub(1, #query):lower() == query:lower()) then
      local label = mocword and word or convert_case(query, word)
      if not seen[label] then
        seen[label] = true
        items[#items + 1] = { label = label, textEdit = { newText = label, range = range } }
      end
    end
  end
  return {
    items = items,
    -- 打ち切った場合や英字が未入力の場合（日本語の直後など）は、入力が進んだら検索し直す
    is_incomplete_forward = mocword or truncated or query == "",
    is_incomplete_backward = mocword,
  }
end

function M:get_completions(ctx, callback)
  local cancelled, completed, process = false, false, nil
  local function finish(words, query)
    vim.schedule(function()
      if cancelled or completed then return end
      completed = true
      callback(response(ctx, words, query, self.kind == "mocword"))
    end)
  end
  local before = ctx.line:sub(1, ctx.cursor[2])
  local query = self.kind == "mocword" and before or before:match("([A-Za-z]+)$")
  if not query or query == "" then
    finish({}, "")
  elseif self.kind == "mocword" or platform.executable("look") then
    local args = self.kind == "mocword" and { "mocword", "-q", query } or { "look", "--", query }
    process = vim.system(args, { text = true }, function(result)
      if result.code ~= 0 and result.code ~= 1 then return finish({}, query) end
      finish(vim.split(result.stdout or "", "\n", { trimempty = true }), query)
    end)
  else
    vim.schedule(function()
      if cancelled then return end
      if not dictionary then dictionary = vim.fn.readfile("/usr/share/dict/words") end
      finish(dictionary, query)
    end)
  end
  return function()
    cancelled = true
    if process then process:kill() end
  end
end

return M
