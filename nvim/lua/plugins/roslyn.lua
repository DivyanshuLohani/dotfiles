return {
	"seblyng/roslyn.nvim",
	ft = { "cs", "razor" },
	opts = {
		filewatching = "auto",
		broad_search = true, -- Searches up for .sln and down for .csproj; essential for Unity projects
		lock_target = false,
	},
}
