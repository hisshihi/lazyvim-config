return {
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        go = function(bufnr)
          if
            require("config.go_tools").module_root(bufnr)
            and vim.fs.root(bufnr, {
              ".golangci.yml",
              ".golangci.yaml",
              ".golangci.toml",
              ".golangci.json",
            })
          then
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
          args = { "fmt", "--stdin" },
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
