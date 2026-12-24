-- lua/set.lua

vim.opt.signcolumn = "yes"
vim.opt.timeoutlen = 400
vim.opt.updatetime = 100
vim.opt.cursorline = true
vim.opt.fileencodings = 'ucs-bom,utf-8,iso-2022-jp,euc-jp,cp932'
vim.opt.nf = "alpha,octal,hex,bin"
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.hlsearch = false
vim.opt.wrapscan = false
vim.opt.relativenumber = true
vim.opt.showtabline = 2
vim.opt.winblend = 15
vim.opt.pumblend = 15
vim.opt.termguicolors = true
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.breakindent = true
vim.opt.inccommand = "split"
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99
vim.opt.foldmethod = "indent"
vim.opt.list = true
vim.opt.listchars = { tab = '»-', trail = '~', extends = '»', precedes = '«', nbsp = '%' }
vim.opt.ambiwidth = "single"
vim.opt.wildmode = "list:full"
vim.opt.wildignore = vim.opt.wildignore + { '*.o', '*.obj', '*.pyc', '*.so', '*.dll' }
vim.opt.mouse = "a"
vim.opt.conceallevel = 0
vim.opt.splitbelow = true
vim.opt.splitright = true
vim.opt.matchpairs:append { "「:」", "（:）" }
vim.opt.formatoptions:append("mM")
vim.opt.sessionoptions:remove { "buffers" }
vim.opt.completeopt = { "menu", "menuone", "noselect" }
vim.o.shada = "!,'100,<0,s10,h" -- % は付けない（前回のバッファ一覧が復元され、開いていないファイルが並ぶため）

-- tmp/ は .gitignore 対象のため、clone 直後の環境では作成が必要
local tmp_dir = vim.fn.stdpath("config") .. "/tmp"
vim.fn.mkdir(tmp_dir, "p")
vim.opt.backupdir = tmp_dir .. "//"
vim.opt.directory = tmp_dir .. "//"
vim.opt.undodir = tmp_dir
vim.opt.undofile = true
vim.opt.viewdir = tmp_dir

