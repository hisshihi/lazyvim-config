-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
vim.keymap.set("n", "<leader>H", function()
  Snacks.win({
    file = vim.fn.stdpath("config") .. "/lazyvim-cheatsheet.md",
    width = 0.8,
    height = 0.85,
    wo = { wrap = true },
  })
end, { desc = "Шпаргалка" })
