local augroup = vim.api.nvim_create_augroup("user_config", { clear = true })

vim.api.nvim_create_autocmd("VimEnter", {
	group = augroup,
	desc = "Clear jumplist on startup",
	callback = function()
		vim.cmd("clearjumps")
	end,
})

vim.api.nvim_create_autocmd({ "TextYankPost", "TextPutPost" }, {
	group = augroup,
	desc = "Highlight on yank or put",
	callback = function()
		vim.hl.hl_op({ higroup = "IncSearch", timeout = 200 })
	end,
})

vim.api.nvim_create_autocmd("WinEnter", {
	group = augroup,
	desc = "Highlight cursor line in active window",
	callback = function()
		vim.wo.cursorline = true
	end,
})

vim.api.nvim_create_autocmd("WinLeave", {
	group = augroup,
	desc = "Hide cursor line in inactive window",
	callback = function()
		vim.wo.cursorline = false
	end,
})

vim.api.nvim_create_autocmd("BufWritePre", {
	group = augroup,
	desc = "Create missing parent directories on save",
	callback = function(event)
		if event.match:match("^%w%w+:[\\/][\\/]") then
			return
		end
		vim.fn.mkdir(vim.fn.fnamemodify(event.file, ":p:h"), "p")
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	group = augroup,
	desc = "Close utility buffers with q",
	callback = function(event)
		local ft = event.match
		local utility_fts = {
			checkhealth = true,
			help = true,
			qf = true,
		}
		if utility_fts[ft] or ft:find("neo%-tree") then
			vim.bo[event.buf].buflisted = false
			vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = event.buf, silent = true })
		end
	end,
})

vim.api.nvim_create_autocmd("BufReadPost", {
	group = augroup,
	desc = "Restore cursor position on file reopen",
	callback = function(event)
		local mark = vim.api.nvim_buf_get_mark(event.buf, '"')
		local line_count = vim.api.nvim_buf_line_count(event.buf)
		local filetype = vim.bo[event.buf].filetype
		local skip_filetypes = { commit = true, gitrebase = true, xxd = true }

		if
			vim.api.nvim_win_get_buf(0) == event.buf
			and mark[1] >= 1
			and mark[1] <= line_count
			and not skip_filetypes[filetype]
			and not vim.wo.diff
		then
			vim.api.nvim_win_set_cursor(0, mark)
		end
	end,
})

vim.api.nvim_create_autocmd("VimResized", {
	group = augroup,
	desc = "Balance splits on terminal resize",
	callback = function()
		vim.cmd.wincmd("=")
	end,
})
