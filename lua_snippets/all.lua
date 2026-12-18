local ls = require("luasnip")
local s = ls.snippet
local t = ls.text_node
local i = ls.insert_node
local f = ls.function_node

-- 現在日時を返すヘルパー関数
local function date_str(format)
  return f(function()
    return os.date(format)
  end)
end

-- 日本語の曜日（短縮形）を返すヘルパー関数
-- ※os.date("%a")は環境(ロケール)によって英語("Fri"等)になるため明示的にマッピング
local function jp_day_short()
  local days = { "日", "月", "火", "水", "木", "金", "土" }
  return f(function()
    local wday = tonumber(os.date("%w")) + 1 -- %wは0(日)〜6(土)
    return days[wday]
  end)
end

return {
  -- Date with year
  s("date-year", {
    date_str("%Y%m%d"),
  }),

  -- Date without year
  s("date", {
    date_str("%m%d"),
  }),

  -- Date stroke
  s("date-stroke", {
    date_str("%Y/%m/%d"),
  }),

  -- Now time
  s("now-time", {
    date_str("%H:%M"),
  }),

  -- Datetime
  s("date-time", {
    date_str("%Y/%m/%d %H:%M"),
  }),

  -- DatetimeJapanStyle (例: 12月18日（金）)
  -- ※VS Codeの $CURRENT_DAY_NAME_SHORT を英語(Fri等)にしたい場合は jp_day_short() を date_str("%a") に変更してください
  s("date-time-japanese-style", {
    date_str("%m"), t("月"), date_str("%d"), t("日（"), jp_day_short(), t("）"),
  })
}
