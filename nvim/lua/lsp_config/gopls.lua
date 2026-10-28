vim.filetype.add({ extension = { gotmpl = "gotmpl" } })

return {
	server = "gopls",
	cmd = { "gopls" },
	root_markers = { "go.work", "go.mod", ".git" },
	settings = {
		gopls = {
			templateExtensions = { "gotmpl" },
		},
	},
}
