-- https://github.com/lewis6991/gitsigns.nvim
return {
	"lewis6991/gitsigns.nvim",
	event = "BufRead",
	opts = {
		signs = {
			add = { text = "┃" },
			change = { text = "┃" },
			delete = { text = "_" },
			topdelete = { text = "‾" },
			changedelete = { text = "~" },
			untracked = { text = "┆" },
		},
		current_line_blame = true,
		current_line_blame_opts = { delay = 500 },
		on_attach = function(bufnr)
			local gitsigns = require("gitsigns")
			local function map(mode, lhs, rhs, desc)
				vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
			end

			map("n", "]c", function()
				if vim.wo.diff then
					vim.cmd.normal({ "]c", bang = true })
				else
					gitsigns.nav_hunk("next")
				end
			end, "Git: Next hunk")
			map("n", "[c", function()
				if vim.wo.diff then
					vim.cmd.normal({ "[c", bang = true })
				else
					gitsigns.nav_hunk("prev")
				end
			end, "Git: Previous hunk")

			map("n", "<leader>gs", gitsigns.stage_hunk, "Git: Stage hunk")
			map("n", "<leader>gr", gitsigns.reset_hunk, "Git: Reset hunk")
			map("x", "<leader>gs", function()
				gitsigns.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, "Git: Stage selection")
			map("x", "<leader>gr", function()
				gitsigns.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, "Git: Reset selection")
			map("n", "<leader>gS", gitsigns.stage_buffer, "Git: Stage buffer")
			map("n", "<leader>gR", gitsigns.reset_buffer, "Git: Reset buffer")
			map("n", "<leader>gp", gitsigns.preview_hunk, "Git: Preview hunk")
			map("n", "<leader>gb", function()
				gitsigns.blame_line({ full = true })
			end, "Git: Blame line")
			map("n", "<leader>gd", gitsigns.diffthis, "Git: Diff against index")
			map({ "o", "x" }, "ih", gitsigns.select_hunk, "Git: Select hunk")
		end,
	},
}
