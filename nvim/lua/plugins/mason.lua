return {
	"mason-org/mason.nvim",
	lazy = false,
	dependencies = {
		"mason-org/mason-lspconfig.nvim",
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		"neovim/nvim-lspconfig",
	},
	config = function()
		-- import mason and mason_lspconfig
		local mason = require("mason")
		local mason_lspconfig = require("mason-lspconfig")
		local mason_tool_installer = require("mason-tool-installer")

		-- enable mason and configure icons
		mason.setup({
			registries = {
				"github:mason-org/mason-registry",
				"github:Crashdummyy/mason-registry",
			},
			ui = {
				icons = {
					package_installed = "✓",
					package_pending = "➜",
					package_uninstalled = "✗",
				},
			},
		})

		mason_lspconfig.setup({
			automatic_enable = false,
			-- servers for mason to install
			ensure_installed = {
				"lua_ls",
				"ts_ls",
				"html",
				"cssls",
				"tailwindcss",
				"angularls",
				"astro",
				"emmet_ls",
				"emmet_language_server",
				"marksman",
				"basedpyright",
				"clangd",
				"omnisharp",
				"prismals",
			},
		})
		mason_tool_installer.setup({
			ensure_installed = {
				"biome",
				"prettier",
				"stylua",
				"isort",
				"pylint",
				"clang-format",
				"denols",
				"codelldb",
				"roslyn",
				"csharpier",
				"netcoredbg",
				"tree-sitter-cli",
			},
		})
	end,
}
