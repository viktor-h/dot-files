return {
  {
    "seblyng/roslyn.nvim",
    ---@module 'roslyn.config'
    ---@type RoslynNvimConfig
    opts = {
      -- Use Roslyn's file watching for better performance
      filewatching = "roslyn",
      -- your configuration comes here; leave empty for default settings
    },
    init = function()
      local function roslyn_notify(msg)
        vim.notify(msg, vim.log.levels.INFO, { title = "roslyn" })
      end

      local function roslyn_target_name(client_id)
        local target = require("roslyn.store").get(client_id)
        if target then
          return vim.fn.fnamemodify(target, ":t")
        end
        return "projects"
      end

      -- roslyn.nvim sends "solution/open" / "project/open" right after the server has initialized
      vim.api.nvim_create_autocmd("LspNotify", {
        callback = function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if not client or client.name ~= "roslyn" then
            return
          end
          local method = args.data.method
          if method == "solution/open" then
            local sln = vim.uri_to_fname(args.data.params.solution)
            roslyn_notify("Roslyn started, loading solution " .. vim.fn.fnamemodify(sln, ":t") .. "...")
          elseif method == "project/open" then
            roslyn_notify("Roslyn started, loading " .. #args.data.params.projects .. " project(s)...")
          end
        end,
      })

      vim.lsp.config("roslyn", {
        handlers = {
          -- Wrap roslyn.nvim's own handler so its diagnostic refresh still runs
          ["workspace/projectInitializationComplete"] = function(err, result, ctx)
            local original = require("roslyn.lsp.handlers")["workspace/projectInitializationComplete"]
            original(err, result, ctx)
            roslyn_notify("Roslyn finished loading " .. roslyn_target_name(ctx.client_id))
          end,
        },
        on_attach = function(client, bufnr)
          vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
          client.server_capabilities.diagnosticProvider = { workspaceDiagnostics = true }

          -- "Run Test" / "Debug Test" lenses above test methods, run through Roslyn's
          -- already-loaded solution (debug uses dap.adapters.coreclr from dap.lua)
          vim.lsp.codelens.enable(true, { bufnr = bufnr, client_id = client.id })
          vim.keymap.set("n", "<leader>tl", vim.lsp.codelens.run,
            { buffer = bufnr, desc = "Run code lens (Roslyn run/debug test)" })
        end,
        settings = {
          ["csharp|background_analysis"] = {
            dotnet_analyzer_diagnostics_scope = "fullSolution",
            dotnet_compiler_diagnostics_scope = "fullSolution",
          },
          -- ["csharp|background_analysis"] = {
          --   dotnet_analyzer_diagnostics_scope = "openFiles",
          --   dotnet_compiler_diagnostics_scope = "openFiles",
          -- },
          ["csharp|inlay_hints"] = {
            -- csharp_enable_inlay_hints_for_implicit_object_creation = true,
            -- csharp_enable_inlay_hints_for_implicit_variable_types = true,
            -- csharp_enable_inlay_hints_for_lambda_parameter_types = true,
            csharp_enable_inlay_hints_for_types = true,
            dotnet_enable_inlay_hints_for_parameters = true,
            dotnet_suppress_inlay_hints_for_parameters_that_match_argument_name = true,
          },
          ["csharp|code_lens"] = {
            dotnet_enable_tests_code_lens = true,
            dotnet_enable_references_code_lens = false,
          },
          ["csharp|completion"] = {
            dotnet_show_completion_items_from_unimported_namespaces = true,
            dotnet_show_name_completion_suggestions = true,
          },
        },
      })
    end,
  },
  -- {
  --   "GustavEikaas/easy-dotnet.nvim",
  --   dependencies = { "nvim-lua/plenary.nvim", "ibhagwan/fzf-lua", "mfussenegger/nvim-dap" },
  --   config = function()
  --     require("easy-dotnet").setup()
  --   end
  -- },
  {
    'nsidorenco/neotest-vstest',
    dependencies = {
      'nvim-neotest/neotest',
    },
  },
}
