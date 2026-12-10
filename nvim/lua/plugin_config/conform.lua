return {
	"stevearc/conform.nvim",
	event = { "BufWritePre" },
	cmd = { "ConformInfo" },
	init = function()
		vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"
	end,
	opts = function()
		local formatters = require("formatters")
		local formatters_by_ft = vim.deepcopy(formatters.by_filetype)
		formatters_by_ft["*"] = formatters.global

		return {
			formatters_by_ft = formatters_by_ft,
			default_format_opts = { lsp_format = "fallback" },
			format_on_save = function(bufnr)
				if vim.api.nvim_buf_get_name(bufnr):match("/node_modules/") then
					return nil
				end
				return { timeout_ms = 1000, lsp_format = "fallback" }
			end,
		}
	end,
}
