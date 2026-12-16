---@type overseer.TempleteDevinition

local template = {
  name = "pandoc: markdown -> pdf",
  desc = "Convert current markdown file to PDF using pandoc",
  builder = function()
    local md_file = vim.fn.expand("%:p")
    if md_file == "" then
      return nil
    end

    local dir        = vim.fn.fnamemodify(md_file, ":h")
    local base       = vim.fn.fnamemodify(md_file, ":t:r")
    local out_pdf   = dir .. "/" .. base .. ".pdf"
    -- PDF_ENGINE 未設定なら pandoc の既定エンジンに任せる
    local pdf_engine = vim.env.PDF_ENGINE
    local engine_args = (pdf_engine and pdf_engine ~= "") and { "--pdf-engine=" .. pdf_engine } or {}

    local css_path   = vim.fn.stdpath("config") .. "/assets/my_style.css"

    ---@type overseer.taskDefinition
    return {
      name = ("[pandoc] %s -> %s"):format(md_file, out_pdf),
      cwd = dir, -- set the working directory for the task
      cmd = { "pandoc" },
      args = vim.list_extend(engine_args, {
        "--standalone",
        "--css", css_path,
        "--resource-path=" .. dir,
        "-o", out_pdf,
        md_file,
      }),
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
