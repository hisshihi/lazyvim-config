-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- Автосохранение только текущего именованного файла при уходе фокуса и смене буфера.
-- Форматирование при сохранении срабатывает и здесь.
vim.api.nvim_create_autocmd({ "FocusLost", "BufLeave" }, {
  group = vim.api.nvim_create_augroup("autosave", { clear = true }),
  nested = true,
  callback = function(event)
    local buf = event.buf
    if
      not vim.api.nvim_buf_is_valid(buf)
      or vim.bo[buf].buftype ~= ""
      or not vim.bo[buf].modified
      or not vim.bo[buf].modifiable
      or vim.bo[buf].readonly
      or vim.api.nvim_buf_get_name(buf) == ""
    then
      return
    end
    vim.api.nvim_buf_call(buf, function()
      vim.cmd.update()
    end)
  end,
})
