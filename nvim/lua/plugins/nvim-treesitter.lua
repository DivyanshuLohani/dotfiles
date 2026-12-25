return {
	"nvim-treesitter/nvim-treesitter",
	build = ":TSUpdate",
	config = function()
		pcall(function()
			local ts_config = require("nvim-treesitter.config")
			local installed = ts_config.get_installed()
			local parsers = { "c_sharp", "prisma" }
			local to_install = {}
			for _, p in ipairs(parsers) do
				if not vim.list_contains(installed, p) then
					table.insert(to_install, p)
				end
			end
			if #to_install > 0 then
				require("nvim-treesitter.install").install(to_install)
			end
		end)
	end,
}
