-- Marp でスライドに変換する（HTML / PDF）

local function template(format, args)
  return {
    name = "marp: markdown -> " .. format,
    desc = "Convert current Marp markdown file to " .. format,
    builder = function()
      local file = vim.fn.expand("%:p")
      return {
        cmd = { "marp" },
        args = vim.list_extend(vim.deepcopy(args), { "--no-stdin", "--allow-local-files", file }),
        cwd = vim.fs.dirname(file),
      }
    end,
  }
end

return {
  condition = { filetype = { "markdown" } },
  generator = function()
    if not require("platform").executable("marp") then
      return "marp が見つかりません"
    end
    return { template("html", {}), template("pdf", { "--pdf", "--pdf-outlines" }) }
  end,
}
