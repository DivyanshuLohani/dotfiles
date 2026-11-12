local autocmd = vim.api.nvim_create_autocmd

-- -- Open Yazi when opening directory
-- autocmd("VimEnter", {
-- 	callback = function(data)
-- 		local directory = vim.fn.isdirectory(data.file) == 1
--
-- 		if directory then
-- 			vim.cmd("Yazi")
-- 		end
-- 	end,
-- })
--
-- Restore cursor position
autocmd("BufReadPost", {
	callback = function()
		local mark = vim.api.nvim_buf_get_mark(0, '"')
		local lcount = vim.api.nvim_buf_line_count(0)

		if mark[1] > 0 and mark[1] <= lcount then
			pcall(vim.api.nvim_win_set_cursor, 0, mark)
		end
	end,
})

-- Treesitter syntax highlighting for supported buffers
autocmd("FileType", {
	callback = function(args)
		pcall(vim.treesitter.start, args.buf)
	end,
})

-- Unity filetypes detection
vim.filetype.add({
	extension = {
		shader = "hlsl",
		cginc = "hlsl",
		compute = "hlsl",
		meta = "yaml",
		unity = "yaml",
		prefab = "yaml",
		asset = "yaml",
		asmdef = "json",
		asmref = "json",
	},
})

-- Ensure ~/.dotnet/tools is available on PATH for dotnet tools (csharpier, etc.)
local dotnet_tools = vim.fn.expand("~/.dotnet/tools")
if vim.fn.isdirectory(dotnet_tools) == 1 and not string.find(vim.env.PATH, dotnet_tools, 1, true) then
	vim.env.PATH = dotnet_tools .. ":" .. vim.env.PATH
end
