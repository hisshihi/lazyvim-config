return {
  {
    "saghen/blink.cmp",
    opts = {
      keymap = {
        ["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
        ["<CR>"] = { "accept", "fallback" },
        ["<Tab>"] = { "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "snippet_backward", "fallback" },
        ["<C-y>"] = { "accept", "fallback" },
      },
      completion = {
        accept = {
          create_undo_point = true,
          auto_brackets = { enabled = true },
        },
        trigger = {
          show_on_blocked_trigger_characters = function()
            if require("config.sql").in_sql() then
              local col = vim.api.nvim_win_get_cursor(0)[2]
              local word = vim.api.nvim_get_current_line():sub(1, col):lower():match("(%a+)%s$")
              local words = { "from", "join", "update", "into", "where", "on", "and", "or", "set", "having" }
              if vim.tbl_contains(words, word) then
                return { "\n", "\t" }
              end
            end
            return { " ", "\n", "\t" }
          end,
        },
      },
      sources = {
        providers = {
          go_sql = { name = "PostgreSQL", module = "config.sql_source" },
        },
        per_filetype = {
          go = function()
            return require("config.sql").in_sql() and { "go_sql" } or { "lsp", "snippets" }
          end,
        },
      },
      fuzzy = {
        sorts = function()
          if require("config.sql").in_sql() then
            -- Сначала колонки (или таблицы после FROM/JOIN), затем качество совпадения.
            return { "sort_text", "exact", "score", "label" }
          end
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
  {
    "saghen/blink.cmp",
    opts = function(_, opts)
      if vim.fn.has("nvim-0.13") == 1 and opts.snippets.preset == "default" then
        -- В 0.13 Neovim сам ведёт стек сниппетов. Без явного preset LazyVim
        -- не подменяет expand обёрткой, которая восстанавливает внешний сниппет.
        opts.snippets.preset = nil
        opts.snippets.expand = function(body)
          if vim.bo.filetype == "go" then
            return vim.snippet.expand(body)
          end
          return LazyVim.cmp.expand(body)
        end
      end
    end,
  },
}
