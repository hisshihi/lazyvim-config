local M = {}

function M.module_root(bufnr)
  return vim.fs.root(bufnr, "go.mod")
end

function M.module_path(bufnr)
  local root = M.module_root(bufnr)
  if not root then
    return nil
  end
  local ok, lines = pcall(vim.fn.readfile, root .. "/go.mod")
  if not ok then
    return nil
  end
  for _, line in ipairs(lines) do
    local path = line:match('^%s*module%s+"([^"]+)"') or line:match("^%s*module%s+([^%s]+)")
    if path then
      return path
    end
  end
end

function M.lint_config(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  local dir = name ~= "" and vim.fs.dirname(name) or nil
  while dir do
    for _, filename in ipairs({ ".golangci.yml", ".golangci.yaml", ".golangci.toml", ".golangci.json" }) do
      local path = dir .. "/" .. filename
      if vim.uv.fs_stat(path) then
        return path
      end
    end
    local parent = vim.fs.dirname(dir)
    dir = parent ~= dir and parent or nil
  end
end

function M.command(bufnr)
  local dir = M.module_root(bufnr)
  while dir do
    local command = dir .. "/bin/golangci-lint"
    if vim.fn.executable(command) == 1 then
      return command
    end
    -- Не выходим за границы workspace или репозитория текущего файла.
    if vim.uv.fs_stat(dir .. "/go.work") or vim.uv.fs_stat(dir .. "/.git") then
      break
    end
    local parent = vim.fs.dirname(dir)
    dir = parent ~= dir and parent or nil
  end
  return "golangci-lint"
end

return M
