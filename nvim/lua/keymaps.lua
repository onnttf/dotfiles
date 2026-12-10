local function map(mode, lhs, rhs, desc, opts)
	opts = vim.tbl_extend("force", {
		silent = true,
		desc = desc,
	}, opts or {})

	vim.keymap.set(mode, lhs, rhs, opts)
end

local function cmd(command)
	return "<cmd>" .. command .. "<cr>"
end

local function copy(value, label)
	vim.fn.setreg("+", value)
	vim.notify(("Copied %s: %s"):format(label, value))
end

local function diagnostic_jump(count, severity)
	return function()
		vim.diagnostic.jump({
			count = count,
			severity = severity and { min = severity } or nil,
		})
	end
end

map("n", "<esc>", function()
	vim.cmd.nohlsearch()
end, "Edit: Clear search highlight")

map("n", "j", "v:count == 0 ? 'gj' : 'j'", "Move: Down", { expr = true })
map("n", "k", "v:count == 0 ? 'gk' : 'k'", "Move: Up", { expr = true })
map({ "n", "x", "o" }, "0", "^", "Move: First non-blank character")
map({ "n", "x", "o" }, "$", "g_", "Move: Last non-blank character")

map("n", "[b", cmd("bprevious"), "Buffer: Previous")
map("n", "]b", cmd("bnext"), "Buffer: Next")
map("n", "<leader>bb", function()
	if vim.fn.bufnr("#") > 0 then
		vim.cmd("buffer #")
	else
		vim.notify("No alternate buffer", vim.log.levels.INFO)
	end
end, "Buffer: Switch to alternate")
map("n", "<leader>bo", function()
	local current = vim.api.nvim_get_current_buf()
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if buf ~= current and vim.bo[buf].buflisted then
			pcall(vim.api.nvim_buf_delete, buf, {})
		end
	end
end, "Buffer: Delete others")
map("n", "<leader>bd", cmd("bdelete"), "Buffer: Delete")

map("n", "<leader>e", cmd("Neotree toggle"), "Toggle explorer")
map("n", "<leader>u", function()
	vim.cmd.packadd("nvim.undotree")
	vim.cmd.Undotree()
end, "Toggle undo tree")

map("n", "grn", vim.lsp.buf.rename, "LSP: Rename")
map("n", "gra", vim.lsp.buf.code_action, "LSP: Code action")
map("n", "grr", vim.lsp.buf.references, "LSP: References")
map("n", "gri", vim.lsp.buf.implementation, "LSP: Implementation")
map("n", "grt", vim.lsp.buf.type_definition, "LSP: Type definition")
map("n", "gO", vim.lsp.buf.document_symbol, "LSP: Document symbols")
map("n", "grx", vim.lsp.codelens.run, "LSP: Run codelens")
map({ "n", "x" }, "<leader>lf", function()
	require("conform").format()
end, "LSP: Format")
map("n", "<leader>li", cmd("checkhealth vim.lsp"), "LSP: Check health")
map("n", "<leader>ll", cmd("log lsp"), "LSP: Open log")

map("n", "[e", diagnostic_jump(-1, vim.diagnostic.severity.ERROR), "Diagnostics: Previous error")
map("n", "]e", diagnostic_jump(1, vim.diagnostic.severity.ERROR), "Diagnostics: Next error")
map("n", "[w", diagnostic_jump(-1, vim.diagnostic.severity.WARN), "Diagnostics: Previous warning")
map("n", "]w", diagnostic_jump(1, vim.diagnostic.severity.WARN), "Diagnostics: Next warning")
map("n", "[i", diagnostic_jump(-1, vim.diagnostic.severity.INFO), "Diagnostics: Previous info")
map("n", "]i", diagnostic_jump(1, vim.diagnostic.severity.INFO), "Diagnostics: Next info")
map("n", "[h", diagnostic_jump(-1, vim.diagnostic.severity.HINT), "Diagnostics: Previous hint")
map("n", "]h", diagnostic_jump(1, vim.diagnostic.severity.HINT), "Diagnostics: Next hint")
map("n", "gl", vim.diagnostic.open_float, "Diagnostics: Open float")
map("n", "<leader>xd", vim.diagnostic.open_float, "Diagnostics: Current line")
map("n", "<leader>xl", vim.diagnostic.setloclist, "Diagnostics: Set location list")
map("n", "<leader>xq", vim.diagnostic.setqflist, "Diagnostics: Set quickfix list")
map("n", "<leader>xt", function()
	vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, "Diagnostics: Toggle")

map("n", "<leader>qo", cmd("copen"), "Quickfix: Open")
map("n", "<leader>qc", cmd("cclose"), "Quickfix: Close")

map("n", "<leader>cp", function()
	copy(vim.api.nvim_buf_get_name(0), "path")
end, "Copy: Absolute path")
map("n", "<leader>cr", function()
	copy(vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":."), "relative path")
end, "Copy: Relative path")
map("n", "<leader>cd", function()
	local diagnostics = vim.diagnostic.get(0, { lnum = vim.api.nvim_win_get_cursor(0)[1] - 1 })
	if #diagnostics == 0 then
		vim.notify("No diagnostics on current line", vim.log.levels.INFO)
		return
	end

	copy(
		table.concat(
			vim.tbl_map(function(diagnostic)
				return diagnostic.message
			end, diagnostics),
			"\n"
		),
		"diagnostics"
	)
end, "Copy: Line diagnostics")

map("n", "<leader>sf", function()
	require("fzf-lua").files()
end, "Search: Files")
map("n", "<leader>sg", function()
	require("fzf-lua").live_grep()
end, "Search: Live grep")
map("n", "<leader>sb", function()
	require("fzf-lua").buffers()
end, "Search: Buffers")
map("n", "<leader>sh", function()
	require("fzf-lua").helptags()
end, "Search: Help tags")
map("n", "<leader>sr", function()
	require("fzf-lua").oldfiles()
end, "Search: Recent files")
map("n", "<leader>sw", function()
	require("fzf-lua").grep_cword()
end, "Search: Word under cursor")
map("n", "<leader>sk", function()
	require("fzf-lua").keymaps()
end, "Search: Keymaps")
map("n", "<leader>sc", function()
	require("fzf-lua").commands()
end, "Search: Commands")
map("n", "<leader>sd", function()
	require("fzf-lua").diagnostics_document()
end, "Search: Document diagnostics")
map("n", "<leader>sD", function()
	require("fzf-lua").diagnostics_workspace()
end, "Search: Workspace diagnostics")

map("n", "<leader>dc", cmd("DapContinue"), "Debug: Start or continue")
map("n", "<leader>du", function()
	require("dapui").toggle()
end, "Debug: Toggle UI")
map("n", "<leader>db", cmd("DapToggleBreakpoint"), "Debug: Toggle breakpoint")
map("n", "<leader>do", cmd("DapStepOver"), "Debug: Step over")
map("n", "<leader>di", cmd("DapStepInto"), "Debug: Step into")
map("n", "<leader>dO", cmd("DapStepOut"), "Debug: Step out")
map("n", "<leader>dt", cmd("DapTerminate"), "Debug: Terminate")
map("n", "<leader>dr", function()
	require("dap").run_to_cursor()
end, "Debug: Run to cursor")
map("n", "<leader>dB", function()
	require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
end, "Debug: Conditional breakpoint")
map("n", "<leader>dL", function()
	require("dap").set_breakpoint(nil, nil, vim.fn.input("Log point message: "))
end, "Debug: Log point")
