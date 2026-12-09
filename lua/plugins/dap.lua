return {
  {
    "mfussenegger/nvim-dap",
    keys = {
      { "<leader>db", "<cmd>DapToggleBreakpoint<cr>", desc = "Toggle breakpoint" },
      { "<leader>dB", function() require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: ")) end, desc = "Conditional breakpoint" },
      { "<leader>dc", function()
        local profiles = require("config.dap_profiles")
        if #profiles == 0 then
          vim.notify("No debug profiles configured in dap_profiles.lua", vim.log.levels.WARN)
          return
        end

        vim.ui.select(profiles, {
          prompt = "Select debug profile:",
          format_item = function(profile)
            return profile.name
          end,
        }, function(selected)
          if selected then
            local dap = require("dap")
            local cwd = vim.fn.getcwd()
            dap.configurations.go[1].program = cwd .. "/" .. selected.dir
            dap.configurations.go[1].env = selected.env or {}
            dap.configurations.go[1].args = selected.args or {}
            dap.continue()
          end
        end)
      end, desc = "Debug (from profiles)" },
      { "<leader>dp", function()
        local profiles = require("config.dap_profiles")
        if #profiles == 0 then
          vim.notify("No debug profiles configured in dap_profiles.lua", vim.log.levels.WARN)
          return
        end

        vim.ui.select(profiles, {
          prompt = "Select debug profile:",
          format_item = function(profile)
            return profile.name
          end,
        }, function(selected)
          if selected then
            local dap = require("dap")
            local cwd = vim.fn.getcwd()
            dap.configurations.go[1].program = cwd .. "/" .. selected.dir
            dap.configurations.go[1].env = selected.env or {}
            dap.configurations.go[1].args = selected.args or {}
            vim.notify("Profile: " .. selected.name .. " configured", vim.log.levels.INFO)
          end
        end)
      end, desc = "Select debug profile (no start)" },
      { "<F5>", "<cmd>DapContinue<cr>", desc = "Debug: Continue / Start" },
      { "<F9>", "<cmd>DapToggleBreakpoint<cr>", desc = "Debug: Toggle breakpoint" },
      { "<F10>", "<cmd>DapStepOver<cr>", desc = "Debug: Step over" },
      { "<F11>", "<cmd>DapStepInto<cr>", desc = "Debug: Step into" },
      { "<S-F11>", "<cmd>DapStepOut<cr>", desc = "Debug: Step out" },
      { "<S-F5>", "<cmd>DapTerminate<cr>", desc = "Debug: Terminate" },
      { "<leader>da", function() require("dap").run_to_cursor() end, desc = "Debug: Run to cursor" },
      { "<leader>du", "<cmd>DapUiToggle<cr>", desc = "Debug: Toggle UI" },
      { "<leader>dr", "<cmd>DapToggleRepl<cr>", desc = "Debug: Toggle REPL" },
      { "<leader>dl", "<cmd>DapRunLast<cr>", desc = "Debug: Run last" },
      { "<leader>dh", function() require("dap.ui.widgets").hover() end, desc = "Debug: Hover eval" },
    },
    config = function()
      local dap = require("dap")

      dap.adapters.delve = {
        type = "server",
        port = "${port}",
        executable = {
          command = "dlv",
          args = { "dap", "--listen=127.0.0.1:${port}" },
        },
      }

      dap.configurations.go = {
        {
          type = "delve",
          name = "Debug",
          mode = "debug",
          request = "launch",
          program = "${workspaceFolder}/cmd/app",
          env = {},
          args = {},
          cwd = "${workspaceFolder}",
          console = "integratedTerminal",
          showLog = false,
        },
        {
          type = "delve",
          name = "Debug test",
          mode = "test",
          request = "launch",
          program = "${filedir}",
          cwd = "${workspaceFolder}",
          console = "integratedTerminal",
          showLog = false,
        },
      }

      -- Улучшенные иконки для breakpoints
      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DapBreakpoint", linehl = "", numhl = "" })
      vim.fn.sign_define("DapBreakpointCondition", { text = "◐", texthl = "DapBreakpointCondition", linehl = "", numhl = "" })
      vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DapStopped", linehl = "DapStoppedLine", numhl = "DapStoppedLine" })

      -- Автоматически открывать REPL при остановке на breakpoint
      dap.listeners.before.event_stopped.dapui = function()
        local dapui = require("dapui")
        dapui.open()
      end
    end,
  },

  {
    "rcarriga/nvim-dap-ui",
    dependencies = { "mfussenegger/nvim-dap", "nvim-neotest/nvim-nio" },
    opts = {
      layouts = {
        {
          elements = {
            { id = "scopes", size = 0.4 },
            { id = "breakpoints", size = 0.3 },
            { id = "stacks", size = 0.3 },
          },
          size = 50,
          position = "left",
        },
        {
          elements = {
            { id = "repl", size = 0.5 },
            { id = "console", size = 0.5 },
          },
          size = 20,
          position = "bottom",
        },
      },
      expand_lines = true,
      floating = {
        max_height = 0.9,
        max_width = 0.6,
        border = "rounded",
      },
      render = {
        indent = 2,
        expand_child = true,
        max_value_lines = 10,
      },
      icons = {
        expanded = "▼",
        collapsed = "▶",
        current_frame = "▶",
      },
      controls = {
        enabled = true,
        element = "repl",
        icons = {
          pause = "⏸",
          play = "▶",
          step_into = "⬇",
          step_over = "⬇",
          step_out = "⬆",
          step_back = "b",
          run_last = "▶▶",
          terminate = "⏹",
          disconnect = "⏏",
        },
      },
    },
    config = function(_, opts)
      local dap, dapui = require("dap"), require("dapui")
      dapui.setup(opts)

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
    end,
  },

  {
    "theHamsta/nvim-dap-virtual-text",
    dependencies = { "mfussenegger/nvim-dap" },
    opts = {
      enabled = true,
      enabled_commands = true,
      highlight_new_as_changed = true,
      highlight_changed_variables = true,
      all_frames = false,
      virt_text_pos = "eol",
      display_callback = function(variable, buf, stackframe, node, options)
        if options.virt_text_pos == "inline" then
          return " = " .. variable.value
        else
          return variable.name .. " = " .. variable.value
        end
      end,
    },
  },
}
