return {
	"stevearc/conform.nvim",
	config = function()
		require("conform").setup({

			formatters_by_ft = {
				javascript = { "prettier" },
				typescript = { "prettier" },
				javascriptreact = { "prettier" },
				typescriptreact = { "prettier" },
				css = { "prettier" },
				html = { "prettier" },
				json = { "prettier" },
				c = { "clang-format" },
				cpp = { "clang-format" },
				cs = { "csharpier" },
			},

			format_on_save = {
				timeout_ms = 500,
				lsp_fallback = true,
			},

		})
	end
}
