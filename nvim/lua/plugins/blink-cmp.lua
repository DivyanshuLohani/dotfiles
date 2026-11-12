return {
	{
		"saghen/blink.cmp",
		version = "v1.*",
		dependencies = {
			"L3MON4D3/LuaSnip",
			"rafamadriz/friendly-snippets",
		},
		config = function()
			require("blink.cmp").setup({
				fuzzy = {
					implementation = "lua",
				},

				keymap = {
					preset = "default",
				},
				completion = {
					menu = {
						auto_show = true,
					},
					documentation = {
						auto_show = true,
					},
					ghost_text = {
						enabled = false,
						show_with_menu = false,
					},
					accept = {
						auto_brackets = {
							enabled = true,
						},
					},
				},
				cmdline = {
					enabled = true,
					keymap = { preset = "cmdline" },
					completion = {
						menu = { auto_show = true },
					},
				},

				sources = {
					default = { "lsp", "path", "buffer", "snippets" },
					providers = {
						lsp = {
							opts = {
								tailwind_color_icon = "󱓻",
							},
						},
					},
				},
				appearance = {
					use_nvim_cmp_as_default = false,
					nerd_font_variant = "mono",
				},
				snippets = {
					preset = "luasnip",
				},
			})
			local vscode_loader = require("luasnip.loaders.from_vscode")
			vscode_loader.lazy_load()
			vscode_loader.lazy_load({
				paths = { vim.fn.stdpath("config") .. "/snippets" },
			})
		end,
	},
}
