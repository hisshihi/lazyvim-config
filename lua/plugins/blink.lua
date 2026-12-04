return {
  {
    "saghen/blink.cmp",
    opts = {
      keymap = {
        ["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
      },
      sources = {
        per_filetype = {
          go = { "lsp", "snippets" },
        },
      },
      fuzzy = {
        sorts = function()
          -- gopls учитывает тип аргумента и поля структуры при ранжировании.
          if vim.bo.filetype == "go" then
            return {
              "exact",
              function(a, b)
                if a.source_id ~= b.source_id then
                  return a.source_id == "lsp"
                end
              end,
              "sort_text",
              "score",
            }
          end
          return { "score", "sort_text" }
        end,
      },
      signature = { enabled = true },
    },
  },
}
