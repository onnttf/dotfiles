local M = {
	global = { "codespell" },
	by_filetype = {},
}

for _, item in ipairs(require("filetypes")) do
	local ok, config = pcall(require, item.module)

	if not ok then
		error(string.format("Failed to load filetype config %q: %s", item.module, config))
	end

	if config.formatters then
		M.by_filetype[item.filetype] = config.formatters
	end
end

return M
