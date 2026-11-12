return {
	"nvim-treesitter/nvim-treesitter",
	build = ":TSUpdate",
	config = function()
		pcall(function()
			local ts_config = require("nvim-treesitter.config")
			local installed = ts_config.get_installed()
			if not vim.list_contains(installed, "c_sharp") then
				require("nvim-treesitter.install").install({ "c_sharp" })
			end
		end)
	end,
}
