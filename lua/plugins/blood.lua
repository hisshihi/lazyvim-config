return {
  {
    "anomalyco/blood",
    branch = "dev",
    lazy = false,
    config = function(plugin)
      vim.opt.rtp:append(plugin.dir .. "/editors/nvim")
      vim.cmd("runtime! ftdetect/blood.lua")

      vim.api.nvim_create_autocmd("FileType", {
        pattern = "blood",
        callback = function()
          vim.wo[0][0].foldmethod = "expr"
          vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
          vim.wo[0][0].foldlevel = 99
        end,
      })

      vim.lsp.config("blood", {
        cmd = { "blood", "lsp" },
        filetypes = { "blood" },
        root_dir = function(bufnr, on_dir)
          local name = vim.api.nvim_buf_get_name(bufnr)
          -- Для вложенных пакетов запускаем один сервер на всё рабочее пространство.
          local root = vim.fs.root(name, "workspace.blood")
            or vim.fs.root(name, "package.blood")
            or vim.fs.root(name, ".git")
          if root then
            on_dir(root)
          end
        end,
      })
      vim.lsp.enable("blood")

      vim.api.nvim_create_autocmd("User", {
        pattern = "TSUpdate",
        callback = function()
          require("nvim-treesitter.parsers").blood = {
            install_info = { url = "https://github.com/anomalyco/tree-sitter-blood" },
          }
        end,
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "blood" } },
  },
}
