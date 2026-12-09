return {
  {
    "mfussenegger/nvim-dap",
    dependencies = { "rcarriga/nvim-dap-ui" },
    config = function()
      local dap, dapui = require("dap"), require("dapui")

      -- Native arm64 build (3.2.0) installed by hand into Mason's package dir, since Mason only
      -- has an x86_64 build for macOS. Don't let Mason update netcoredbg or it will replace it.
      local netcoredbg_path = vim.fn.stdpath("data") .. "/mason/bin/netcoredbg"

      local netcoredbg_adapter = {
        type = "executable",
        command = netcoredbg_path,
        args = { "--interpreter=vscode" },
      }

      dap.adapters.netcoredbg = netcoredbg_adapter -- needed for normal debugging
      dap.adapters.coreclr = netcoredbg_adapter    -- needed for unit test debugging

      local dotnet = require("custom.nvim-dap-dotnet-dll-hunter")

      dap.configurations.cs = {
        {
          type = "coreclr",
          name = "launch - netcoredbg",
          request = "launch",
          program = function()
            return dotnet.build_dll_path()
          end,
        },
      }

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

      dapui.setup()

      vim.keymap.set("n", "<leader>dq", function()
        dap.terminate()
        dap.clear_breakpoints()
      end, { desc = "Terminate and clear breakpoints" })
      vim.keymap.set("n", "<F5>", dap.continue, { desc = "Start/continue debugging" })
      vim.keymap.set("n", "<F10>", dap.step_over, { desc = "Step over" })
      vim.keymap.set("n", "<F11>", dap.step_into, { desc = "Step into" })
      vim.keymap.set("n", "<F12>", dap.step_out, { desc = "Step out" })
      vim.keymap.set("n", "<leader>b", dap.toggle_breakpoint, { desc = "Toggle breakpoint" })
      vim.keymap.set("n", "<leader>dO", dap.step_over, { desc = "Step over (alt)" })
      vim.keymap.set("n", "<leader>dC", dap.run_to_cursor, { desc = "Run to cursor" })
      vim.keymap.set("n", "<leader>dr", dap.repl.toggle, { desc = "Toggle DAP REPL" })
      vim.keymap.set("n", "<leader>dj", dap.down, { desc = "Go down stack frame" })
      vim.keymap.set("n", "<leader>dk", dap.up, { desc = "Go up stack frame" })
      vim.keymap.set("n", "<space>de", function()
        dapui.eval(nil, { enter = true })
      end, { desc = "Eval under cursor" })

      vim.fn.sign_define('DapBreakpoint',
        {
          text = '⚪',
          texthl = 'DapBreakpointSymbol',
          linehl = 'DapBreakpoint',
          numhl = 'DapBreakpoint'
        })

      vim.fn.sign_define('DapStopped',
        {
          text = '🔴',
          texthl = 'yellow',
          linehl = 'DapBreakpoint',
          numhl = 'DapBreakpoint'
        })
      vim.fn.sign_define('DapBreakpointRejected',
        {
          text = '⭕',
          texthl = 'DapStoppedSymbol',
          linehl = 'DapBreakpoint',
          numhl = 'DapBreakpoint'
        })
    end
  },
  {
    "rcarriga/nvim-dap-ui",
    dependencies = { "nvim-neotest/nvim-nio" }
  },
  -- Only used to ship the arm64 netcoredbg binary; its setup() is not called because it
  -- would overwrite the adapters and launch configuration above.
  {
    "Cliffback/netcoredbg-macOS-arm64.nvim",
    lazy = true,
  }
}
