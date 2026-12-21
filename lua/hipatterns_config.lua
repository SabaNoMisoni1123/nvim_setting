-- lua/hipatterns_config.lua
-- mini.hipatterns: ファイルタイプ別に、決めた文字列だけをハイライトする
local M = {}

-- INFO の印象（青系）のハイライト。colorscheme を変えても読めるよう、色は colorscheme から取る
--   背景: DiagnosticInfo の前景色（colorscheme の INFO 色）
--   文字: Normal の背景色（背景と文字が必ず反転した組み合わせになり、コントラストが保たれる）
local function define_highlight()
  local info = vim.api.nvim_get_hl(0, { name = "DiagnosticInfo", link = false })
  local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })

  if not info.fg then
    -- INFO 色が取れない colorscheme では、既存のグループに任せる
    vim.api.nvim_set_hl(0, "WatchmeInfo", { link = "DiagnosticInfo" })
    return
  end

  -- 背景が透過の colorscheme では Normal に bg が無いので、明暗で白黒を選ぶ
  local fg = normal.bg or (vim.o.background == "dark" and 0x000000 or 0xffffff)
  vim.api.nvim_set_hl(0, "WatchmeInfo", { fg = fg, bg = info.fg, bold = true })
end

function M.setup()
  define_highlight()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("hipatterns_config", { clear = true }),
    desc = "Redefine WatchmeInfo highlight",
    callback = define_highlight,
  })

  require("mini.hipatterns").setup({
    highlighters = {
      -- markdown の "WATCHME: " だけ。"WATCHME:" の部分に色を付け、後ろの空白と本文には付けない
      -- ()（位置キャプチャ）で囲んだ範囲だけが色付けの対象になる
      watchme = {
        pattern = function(buf_id)
          if vim.bo[buf_id].filetype ~= "markdown" then
            return nil
          end
          return "%f[%w]()WATCHME:()%s"
        end,
        group = "WatchmeInfo",
      },
    },
  })
end

return M
