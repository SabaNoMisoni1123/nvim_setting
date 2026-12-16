---@type overseer.TempleteDevinition

local template = {
  name = "pandoc: markdown -> html (self-contained)",
  desc = "Convert current markdown file to standalone self-contained HTML using pandoc",
  builder = function()
    local md_file = vim.fn.expand("%:p")
    if md_file == "" then
      return nil
    end

    local dir        = vim.fn.fnamemodify(md_file, ":h")
    local base       = vim.fn.fnamemodify(md_file, ":t:r")
    local out_html   = dir .. "/" .. base .. ".html"

    local css_path   = vim.fn.stdpath("config") .. "/assets/my_style.css"

    ---@type overseer.taskDefinition
    return {
      name = ("[pandoc] %s -> %s"):format(md_file, out_html),
      cwd = dir, -- set the working directory for the task
      cmd = { "pandoc" },
      args = {
        "-f", "markdown+east_asian_line_breaks",
        "-t", "html",
        "--self-contained",
        "--standalone",
        "--css", css_path,
        "--resource-path=" .. dir,
        "-o", out_html,
        md_file,
      },
      -- env = {}, -- additional environment variables
    }
  end,
  -- tags = {},
  -- params = {
  --   -- See :help overseer-params
  -- },
  condition = {
    filetype = { "markdown" },
  },

}

-- 必要なコマンドがない端末では、タスク一覧に出さない
return {
  condition = template.condition,
  generator = function()
    if not require("platform").first_executable({ "pandoc" }) then
      return "pandoc が見つかりません"
    end
    return { template }
  end,
}
