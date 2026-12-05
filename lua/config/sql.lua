local M = {}
local fallback

local function valid_service(name)
  return name ~= nil and name:match("^[a-zA-Z0-9_.-]+$") ~= nil
end

function M.connection(buf)
  local path = vim.api.nvim_buf_get_name(buf)
  local marker
  if path ~= "" then
    local dir = vim.fs.dirname(path)
    local root = vim.fs.root(buf, { ".git", "go.work" }) or vim.fs.root(buf, "go.mod") or dir
    marker = vim.fs.find(".pgservice", {
      path = dir,
      stop = vim.fs.dirname(root) ~= root and vim.fs.dirname(root) or nil,
      upward = true,
      type = "file",
    })[1]
  end
  local service = fallback
  if marker then
    local ok, lines = pcall(vim.fn.readfile, marker, "", 2)
    service = ok and #lines == 1 and vim.trim(lines[1]) or nil
    if not valid_service(service) then
      return nil, "В .pgservice должна быть ровно одна строка с именем сервиса"
    end
  end
  if not service then
    return nil, "Укажите сервис в .pgservice или через :GoSQLService имя"
  end
  return "postgresql:///?service=" .. service
end

function M.region(buf, cursor)
  if vim.bo[buf].filetype ~= "go" then
    return
  end
  local parser = vim.treesitter.get_parser(buf, "go", { error = false })
  if not parser then
    return
  end
  local row, col = cursor[1] - 1, cursor[2]
  parser:parse({ row, 0, row + 1, 0 })
  local sql = parser:children().sql
  if sql then
    for _, ranges in pairs(sql:included_regions()) do
      local r = ranges[1]
      -- Конец включён: в Insert курсор перед закрывающей кавычкой стоит на её позиции.
      if
        #ranges == 1
        and (row > r[1] or row == r[1] and col >= r[2])
        and (row < r[4] or row == r[4] and col <= r[5])
      then
        return r
      end
    end
  end
end

function M.in_sql()
  return M.region(vim.api.nvim_get_current_buf(), vim.api.nvim_win_get_cursor(0)) ~= nil
end

function M.text(buf, region)
  local sr, sc, _, er, ec = unpack(region)
  local line = vim.api.nvim_buf_get_lines(buf, sr, sr + 1, false)[1]
  return vim.api.nvim_buf_get_text(buf, sr, sc, er, ec, {}), sc > 0 and line:sub(sc, sc) == '"'
end

local function warn(message)
  vim.notify(message, vim.log.levels.WARN, { title = "Go SQL" })
end

local function explain()
  local buf = vim.api.nvim_get_current_buf()
  local region = M.region(buf, vim.api.nvim_win_get_cursor(0))
  if not region then
    return warn("Поместите курсор внутрь SQL-строки Go")
  end
  local url, err = M.connection(buf)
  if not url then
    return warn(err)
  end
  if vim.fn.executable("psql") ~= 1 then
    return warn("psql не найден в PATH")
  end
  local lines, interpreted = M.text(buf, region)
  local sql = vim.trim(table.concat(lines, "\n")):gsub(";$", "")
  -- Допускаем только один оператор. Даже точки с запятой в SQL-литералах отклоняем.
  if sql:find(";", 1, true) or (interpreted and sql:find("\\", 1, true)) then
    return warn(
      "EXPLAIN принимает один запрос без внутренних `;` и без Go escape-последовательностей"
    )
  end
  -- -c отправляет SQL серверу, без обработки psql-метакоманд из Go-строки.
  vim.system(
    {
      "psql",
      "-X",
      "-w",
      "-q",
      "-v",
      "ON_ERROR_STOP=1",
      "-P",
      "pager=off",
      "--dbname",
      url,
      "-c",
      "BEGIN READ ONLY; SET LOCAL statement_timeout = '5s'",
      "-c",
      "EXPLAIN " .. sql,
      "-c",
      "ROLLBACK",
    },
    {
      text = true,
      timeout = 12000,
    },
    vim.schedule_wrap(function(result)
      if result.code ~= 0 then
        return warn(
          vim.trim(result.stderr or "") ~= "" and vim.trim(result.stderr) or "psql не вернул план"
        )
      end
      local output = vim.api.nvim_create_buf(false, true)
      vim.bo[output].bufhidden = "wipe"
      vim.api.nvim_buf_set_lines(output, 0, -1, false, vim.split(vim.trim(result.stdout), "\n"))
      vim.bo[output].modifiable = false
      vim.cmd("botright split")
      vim.api.nvim_win_set_buf(0, output)
      vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = output })
    end)
  )
end

function M.setup()
  vim.api.nvim_create_user_command("GoSQLService", function(args)
    if args.args ~= "" and not valid_service(args.args) then
      return warn(
        "Имя сервиса может содержать только буквы ASCII, цифры, '.', '_' и '-'"
      )
    end
    fallback = args.args ~= "" and args.args or nil
    vim.notify(
      fallback and "Резервный сервис: " .. fallback or "Резервный сервис сброшен"
    )
  end, { nargs = "?", desc = "Задать / сбросить резервный PostgreSQL-сервис для Go" })
  vim.api.nvim_create_user_command(
    "GoSQLExplain",
    explain,
    { desc = "Показать EXPLAIN под курсором (без ANALYZE)" }
  )
end

return M
