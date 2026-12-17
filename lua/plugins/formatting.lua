return {
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        go = function(bufnr)
          local tools = require("config.go_tools")
          if tools.module_root(bufnr) and tools.lint_config(bufnr) then
            return { "golangci_project" }
          end
          return { "goimports", "gofumpt" }
        end,
      },
      formatters = {
        golangci_project = {
          command = function(_, ctx)
            return require("config.go_tools").command(ctx.buf)
          end,
          args = function(_, ctx)
            return { "fmt", "--stdin", "--config", require("config.go_tools").lint_config(ctx.buf) }
          end,
          stdin = true,
          cwd = function(_, ctx)
            return require("config.go_tools").module_root(ctx.buf)
          end,
          require_cwd = true,
        },
      },
    },
  },
}
