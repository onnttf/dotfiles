vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("options")
require("plugin")
require("autocmds")
require("keymaps")

vim.schedule(function()
	require("filetype")
end)
