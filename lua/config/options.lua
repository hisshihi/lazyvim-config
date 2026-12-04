-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- 8 строк контекста вокруг курсора (в LazyVim по умолчанию 4)
vim.opt.scrolloff = 8

-- Буфер обмена: дефолт LazyVim (unnamedplus). Удаление (d, dd, x, c) и yank
-- копируют в системный буфер, p вставляет оттуда же.
