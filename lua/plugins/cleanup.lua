-- Отключение плагинов LazyVim, которые не нужны в терминальной Go-разработке.
return {
  -- превью Markdown в браузере (в терминале остаётся render-markdown)
  { "iamcco/markdown-preview.nvim", enabled = false },
  -- автозакрытие HTML/JSX-тегов
  { "windwp/nvim-ts-autotag", enabled = false },
  -- запасная тема, используется catppuccin
  { "folke/tokyonight.nvim", enabled = false },
  -- автоустановка DAP-адаптеров через Mason (delve уже стоит отдельно)
  { "jay-babu/mason-nvim-dap.nvim", enabled = false },
}
