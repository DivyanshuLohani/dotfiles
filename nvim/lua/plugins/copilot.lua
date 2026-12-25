return {
	"zbirenbaum/copilot.lua",
	cmd = "Copilot",
	event = "InsertEnter",
	keys = {
		{ "<leader>ct", "<cmd>Copilot toggle<CR>", desc = "Toggle Copilot" },
		{
			"<C-CR>",
			function()
				require("copilot.suggestion").next()
			end,
			mode = "i",
			desc = "Copilot force suggestion",
		},
	},
	opts = {
		panel = {
			enabled = true,
			auto_refresh = true,
		},
		suggestion = {
			enabled = true,
			auto_trigger = true,
			keymap = {
				accept = "<Tab>",
				next = "<M-]>",
				prev = "<M-[>",
				dismiss = "<C-]>",
			},
		},
		workspace_folders = {
			vim.fn.getcwd(),
		},
	},
}
