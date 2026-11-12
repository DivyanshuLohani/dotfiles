return {
	"mfussenegger/nvim-dap",
	dependencies = {
		"rcarriga/nvim-dap-ui",
		"nvim-neotest/nvim-nio",
		"theHamsta/nvim-dap-virtual-text",
		"jay-babu/mason-nvim-dap.nvim",
		"williamboman/mason.nvim",
		{
			"ownself/nvim-dap-unity",
			build = function()
				pcall(function()
					require("nvim-dap-unity").install()
				end)
			end,
		},
	},
	config = function()
		local dap = require("dap")
		local dapui = require("dapui")
		local dap_vt = require("nvim-dap-virtual-text")
		local mason_dap = require("mason-nvim-dap")

		-- Setup Virtual Text
		dap_vt.setup({
			commented = true,
		})

		-- Setup DAP UI
		dapui.setup()

		-- Automatically open/close DAP UI when debugging starts/ends
		dap.listeners.before.attach.dapui_config = function()
			dapui.open()
		end
		dap.listeners.before.launch.dapui_config = function()
			dapui.open()
		end
		dap.listeners.before.event_terminated.dapui_config = function()
			dapui.close()
		end
		dap.listeners.before.event_exited.dapui_config = function()
			dapui.close()
		end

		-- Setup Mason DAP integration
		mason_dap.setup({
			ensure_installed = {
				"codelldb",
				"python",
				"js-debug-adapter",
				"netcoredbg",
			},
			automatic_installation = true,
			handlers = {
				function(config)
					mason_dap.default_setup(config)
				end,
			},
		})

		-- Native GDB Adapter setup (System GDB with DAP support)
		dap.adapters.gdb = {
			type = "executable",
			command = "gdb",
			args = { "--interpreter=dap", "--eval-command", "set print pretty on" },
		}

		-- .NET / C# Adapter setup (netcoredbg)
		dap.adapters.coreclr = {
			type = "executable",
			command = "netcoredbg",
			args = { "--interpreter=vscode" },
		}

		-- Setup Unity DAP integration
		pcall(function()
			require("nvim-dap-unity").setup({
				auto_setup_dap = true,
			})
		end)

		-- Helper function to find, cache, or prompt for executable
		local function get_executable(opts)
			opts = opts or {}
			-- Reuse cached executable if it exists and is executable
			if not opts.force_reselect and vim.g.dap_executable_path and vim.fn.executable(vim.g.dap_executable_path) == 1 then
				return vim.g.dap_executable_path
			end

			local cwd = vim.fn.getcwd()
			local candidates = {}

			-- Auto-detect executable binaries in build directory or current directory
			local scan_dirs = { cwd .. "/build", cwd }
			for _, dir in ipairs(scan_dirs) do
				if vim.fn.isdirectory(dir) == 1 then
					local p = io.popen('find "' .. dir .. '" -maxdepth 2 -type f -executable ! -name "*.sh" ! -name "*.py" ! -name "CMake*" 2>/dev/null')
					if p then
						for line in p:lines() do
							table.insert(candidates, line)
						end
						p:close()
					end
				end
			end

			local chosen_path = nil
			if #candidates == 1 and not opts.force_reselect then
				chosen_path = candidates[1]
			elseif #candidates > 1 then
				local default_val = (vim.g.dap_executable_path and vim.g.dap_executable_path ~= "") and vim.g.dap_executable_path or candidates[1]
				chosen_path = vim.fn.input("Path to executable: ", default_val, "file")
			else
				local default_val = (vim.g.dap_executable_path and vim.g.dap_executable_path ~= "") and vim.g.dap_executable_path or (cwd .. "/build/")
				chosen_path = vim.fn.input("Path to executable: ", default_val, "file")
			end

			if chosen_path and chosen_path ~= "" and vim.fn.filereadable(chosen_path) == 1 then
				vim.g.dap_executable_path = chosen_path
			end

			return chosen_path
		end

		-- C / C++ / Rust configurations
		local cpp_config = {
			{
				name = "CMake Build & Launch (gdb)",
				type = "gdb",
				request = "launch",
				program = function()
					print("Building CMake project (cmake --build build)...")
					local build_output = vim.fn.system("cmake --build build")
					if vim.v.shell_error ~= 0 then
						vim.notify("CMake build failed:\n" .. build_output, vim.log.levels.ERROR)
						return nil
					end
					vim.notify("CMake build succeeded!", vim.log.levels.INFO)
					return get_executable()
				end,
				cwd = "${workspaceFolder}",
				stopOnEntry = false,
			},
			{
				name = "CMake Build & Launch (codelldb)",
				type = "codelldb",
				request = "launch",
				program = function()
					print("Building CMake project (cmake --build build)...")
					local build_output = vim.fn.system("cmake --build build")
					if vim.v.shell_error ~= 0 then
						vim.notify("CMake build failed:\n" .. build_output, vim.log.levels.ERROR)
						return nil
					end
					vim.notify("CMake build succeeded!", vim.log.levels.INFO)
					return get_executable()
				end,
				cwd = "${workspaceFolder}",
				stopOnEntry = false,
			},
			{
				name = "Launch Executable (gdb)",
				type = "gdb",
				request = "launch",
				program = function()
					return get_executable()
				end,
				cwd = "${workspaceFolder}",
				stopOnEntry = false,
			},
			{
				name = "Launch Executable (codelldb)",
				type = "codelldb",
				request = "launch",
				program = function()
					return get_executable()
				end,
				cwd = "${workspaceFolder}",
				stopOnEntry = false,
			},
			{
				name = "Attach to Process (gdb)",
				type = "gdb",
				request = "attach",
				pid = require("dap.utils").pick_process,
				cwd = "${workspaceFolder}",
			},
		}

		dap.configurations.c = cpp_config
		dap.configurations.cpp = cpp_config
		dap.configurations.rust = cpp_config
		dap.configurations.cs = {
			{
				name = "Attach to Unity Editor",
				type = "unity",
				request = "attach",
			},
			{
				name = "Launch .NET Executable (netcoredbg)",
				type = "coreclr",
				request = "launch",
				program = function()
					return vim.fn.input("Path to dll: ", vim.fn.getcwd() .. "/bin/Debug/", "file")
				end,
				cwd = "${workspaceFolder}",
				stopAtEntry = false,
			},
			{
				name = "Attach to Process (netcoredbg)",
				type = "coreclr",
				request = "attach",
				processId = require("dap.utils").pick_process,
			},
		}

		-- Customize DAP signs
		vim.fn.sign_define("DapBreakpoint", { text = "🛑", texthl = "DapBreakpoint", linehl = "", numhl = "" })
		vim.fn.sign_define("DapBreakpointCondition", { text = "🔍", texthl = "DapBreakpointCondition", linehl = "", numhl = "" })
		vim.fn.sign_define("DapLogPoint", { text = "💬", texthl = "DapLogPoint", linehl = "", numhl = "" })
		vim.fn.sign_define("DapStopped", { text = "▶️", texthl = "DapStopped", linehl = "DapStoppedLine", numhl = "" })
		vim.fn.sign_define("DapBreakpointRejected", { text = "⚠️", texthl = "DapBreakpointRejected", linehl = "", numhl = "" })

		-- Keymaps
		local map = vim.keymap.set

		-- Debugging Controls
		map("n", "<leader>db", dap.toggle_breakpoint, { desc = "DAP: Toggle Breakpoint" })
		map("n", "<leader>dB", function()
			dap.set_breakpoint(vim.fn.input("Breakpoint condition: "))
		end, { desc = "DAP: Set Conditional Breakpoint" })

		map("n", "<leader>dc", dap.continue, { desc = "DAP: Start/Continue" })
		map("n", "<leader>di", dap.step_into, { desc = "DAP: Step Into" })
		map("n", "<leader>do", dap.step_over, { desc = "DAP: Step Over" })
		map("n", "<leader>dO", dap.step_out, { desc = "DAP: Step Out" })
		map("n", "<leader>dr", dap.repl.open, { desc = "DAP: Open REPL" })
		map("n", "<leader>dl", dap.run_last, { desc = "DAP: Run Last" })
		map("n", "<leader>dt", dap.terminate, { desc = "DAP: Terminate" })

		-- Executable Management
		map("n", "<leader>dx", function()
			get_executable({ force_reselect = true })
		end, { desc = "DAP: Select/Change Executable Path" })

		-- DAP UI Controls
		map("n", "<leader>du", dapui.toggle, { desc = "DAP UI: Toggle" })
		map({ "n", "v" }, "<leader>de", dapui.eval, { desc = "DAP UI: Evaluate Expression" })

		-- Quick Fn keys
		map("n", "<F5>", dap.continue, { desc = "DAP: Start/Continue" })
		map("n", "<F10>", dap.step_over, { desc = "DAP: Step Over" })
		map("n", "<F11>", dap.step_into, { desc = "DAP: Step Into" })
		map("n", "<F12>", dap.step_out, { desc = "DAP: Step Out" })
	end,
}
