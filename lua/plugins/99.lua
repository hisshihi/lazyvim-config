return {
  "ThePrimeagen/99",

  dependencies = {
    "saghen/blink.cmp",
    {
      "saghen/blink.compat",
      version = "*",
      opts = {},
    },
    "folke/which-key.nvim",
    {
      "ibhagwan/fzf-lua",
      lazy = false,
      opts = {},
    },
  },

  config = function()
    local ai = require("99")

    ai.setup({
      provider = ai.Providers.OpenCodeProvider,
      model = "routerhub/deepseek-v4.1-flash-1214",

      tmp_dir = "./.99",

      display_errors = true,
      auto_add_skills = true,

      logger = {
        level = ai.DEBUG,
        path = vim.fn.stdpath("state") .. "/99.log",
        print_on_error = true,
      },

      completion = {
        source = "blink",

        custom_rules = {
          vim.fn.stdpath("config") .. "/skills",
        },

        files = {
          enabled = true,
          max_file_size = 102400,
          max_files = 5000,
        },
      },

      md_files = {
        "AGENTS.md",
      },
    })

    require("which-key").add({
      { "<leader>9", group = "AI (99)", mode = { "n", "v" } },
      { "<leader>9w", group = "Worker" },
    })
  end,

  keys = {
    {
      "<leader>9s",
      function()
        require("99").search({})
      end,
      desc = "AI Search",
    },
    {
      "<leader>9v",
      function()
        require("99").visual({})
      end,
      mode = "v",
      desc = "AI Edit Selection",
    },
    {
      "<leader>9o",
      function()
        require("99").open()
      end,
      desc = "AI Open Results",
    },
    {
      "<leader>9x",
      function()
        require("99").stop_all_requests()
      end,
      desc = "AI Stop Requests",
    },
    {
      "<leader>9c",
      function()
        require("99").clear_previous_requests()
      end,
      desc = "AI Clear History",
    },
    {
      "<leader>9l",
      function()
        require("99").view_logs()
      end,
      desc = "AI View Logs",
    },
    {
      "<leader>9m",
      function()
        require("99.extensions.fzf_lua").select_model()
      end,
      desc = "AI Select Model",
    },
    {
      "<leader>9p",
      function()
        require("99.extensions.fzf_lua").select_provider()
      end,
      desc = "AI Select Provider",
    },
    {
      "<leader>9ww",
      function()
        require("99").Extensions.Worker.set_work()
      end,
      desc = "AI Set Work",
    },
    {
      "<leader>9ws",
      function()
        require("99").Extensions.Worker.search()
      end,
      desc = "AI Search Remaining Work",
    },
  },
}
