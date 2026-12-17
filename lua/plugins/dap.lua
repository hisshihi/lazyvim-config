return {
  {
    "mfussenegger/nvim-dap",
    keys = {
      { "<F5>", function() require("dap").continue() end, desc = "Debug: start / continue" },
      { "<F9>", function() require("dap").toggle_breakpoint() end, desc = "Debug: toggle breakpoint" },
      { "<F10>", function() require("dap").step_over() end, desc = "Debug: step over" },
      { "<F11>", function() require("dap").step_into() end, desc = "Debug: step into" },
      { "<S-F11>", function() require("dap").step_out() end, desc = "Debug: step out" },
      { "<S-F5>", function() require("dap").terminate() end, desc = "Debug: terminate" },
    },
  },
  {
    "nvim-neotest/neotest",
    opts = {
      adapters = {
        ["neotest-golang"] = {
          dap_mode = "manual",
          dap_manual_config = function()
            return {
              type = "go",
              request = "launch",
              mode = "test",
              name = "Debug test",
              cwd = vim.fs.root(0, "go.mod") or vim.fn.getcwd(),
              outputMode = "remote",
            }
          end,
        },
      },
    },
  },
}
