---@type overseer.TemplateDefinition

local template = {
  name = "Python Template",
  builder = function()
    local file = vim.fn.expand("%")
    ---@type overseer.TaskDefinition
    return {
      -- Ubuntu は python3 のみのことが多い。Windows の python3 はストア用スタブの場合がある
      cmd = { require("platform").first_executable({ "python", "python3" }) or "python" },
      args = { file },
      -- cwd = "" -- set the working directory for the task
      -- env = {} -- additional environment variables
    }
  end,
  desc = "Python Template",
  tags = {},
  params = {
    -- See :help overseer-params
  },
  condition = {
    filetype = { "python" },
    -- dir = "str"
  },

}

-- 必要なコマンドがない端末では、タスク一覧に出さない
return {
  condition = template.condition,
  generator = function()
    if not require("platform").first_executable({ "python", "python3" }) then
      return "python が見つかりません"
    end
    return { template }
  end,
}
