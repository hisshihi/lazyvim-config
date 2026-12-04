-- Protobuf: подсветка через treesitter и тип файла для конфигов buf.
-- Сам LSP (buf lsp) уже включается автоматически через mason-lspconfig.
return {
  {
    "nvim-treesitter/nvim-treesitter",
    init = function()
      vim.filetype.add({
        filename = {
          ["buf.yaml"] = "buf-config",
          ["buf.gen.yaml"] = "buf-config",
          ["buf.policy.yaml"] = "buf-config",
          ["buf.lock"] = "buf-config",
        },
      })
      -- подсветка buf-конфигов как yaml
      vim.treesitter.language.register("yaml", "buf-config")
    end,
    opts = {
      -- sql оставляем после удаления extra lang.sql
      ensure_installed = { "proto", "sql" },
    },
  },
}
