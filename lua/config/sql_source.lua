local sql = require("config.sql")
local scope = require("config.sql_scope")
local catalog = require("config.sql_columns")
local api = vim.api
local Source = {}
local scratch, connected
local retry_after = {}
local omni = "vim_dadbod_completion#omni"

function Source.new()
  return setmetatable({}, { __index = Source })
end

function Source:get_trigger_characters()
  return { ".", " " }
end

local function complete(url, lines, row, col)
  if not scratch or not api.nvim_buf_is_valid(scratch) then
    scratch = api.nvim_create_buf(false, true)
    api.nvim_buf_call(scratch, function()
      -- Запускаем fetch сами, после установки b:db.
      vim.cmd("noautocmd setlocal filetype=sql")
    end)
    connected = nil
  end
  -- Не даём нормальному режиму зажать курсор на последнем символе строки.
  lines[row] = lines[row] .. " "
  api.nvim_buf_set_lines(scratch, 0, -1, false, lines)
  return api.nvim_buf_call(scratch, function()
    vim.b.db = url
    if connected ~= url then
      -- Dadbod проверяет w:db и t:db раньше b:db; не наследуем чужое подключение.
      local old = vim.w.db
      vim.w.db = url
      local ok, err = pcall(vim.fn["vim_dadbod_completion#fetch"], scratch)
      vim.w.db = old
      if not ok then
        error(err)
      end
      connected = url
    end

    api.nvim_win_set_cursor(0, { row, col })
    local start = col == 0 and -1 or vim.fn[omni](1, "")
    if start < 0 then
      start = col
      if lines[row]:sub(col, col) ~= "." then
        -- Omnifunc возвращает пустой список для пустого base, кроме trigger-символа.
        -- Точка ставится только в scratch и не попадает в Go-строку или SQL на сервере.
        api.nvim_buf_set_text(scratch, row - 1, col, row - 1, col, { "." })
        api.nvim_win_set_cursor(0, { row, col + 1 })
      end
    end
    local base = lines[row]:sub(start + 1, col)
    return { matches = vim.fn[omni](0, base), width = col - start }
  end)
end

local relation_keywords = { from = true, join = true, update = true, into = true }

local function prefers_relations(lines, row, col)
  local prefix = table.concat(lines, "\n", 1, row - 1) .. "\n" .. lines[row]:sub(1, col)
  local keyword = prefix:lower():match("%f[%w_]([%a]+)%s+[%w_.]*$")
  return relation_keywords[keyword] == true
end

function Source:get_completions(ctx, callback, retried)
  local items = {}
  local function finish()
    callback({ items = items, is_incomplete_forward = true, is_incomplete_backward = true })
  end
  local region = sql.region(ctx.bufnr, ctx.cursor)
  local url = region and sql.connection(ctx.bufnr)
  if not url or (retry_after[url] or 0) > vim.uv.now() then
    return finish()
  end
  require("lazy").load({ plugins = { "vim-dadbod-completion" } })
  local lines, interpreted = sql.text(ctx.bufnr, region)
  local row = ctx.cursor[1] - region[1]
  local col = ctx.cursor[2] - (row == 1 and region[2] or 0)
  local prefix = lines[row]:sub(1, col)
  local qualified = prefix:match("%.[%w_]*$") ~= nil
  local qualifier = prefix:match("([%w_]+)%.[%w_]*$")
  local relations_first = prefers_relations(lines, row, col)
  local relations = not relations_first and scope.relations(lines, row, col, prefix:sub(-1) == ".") or {}
  if qualifier then
    relations = vim.tbl_filter(function(r)
      return (r.alias or r.name) == qualifier:lower()
    end, relations)
  end
  local scoped = #relations > 0
  local ok, result = true, { matches = {}, width = #(prefix:match("[%w_]*$") or "") }
  if not (scoped and qualified) then
    ok, result = pcall(complete, url, lines, row, col)
  end
  if not ok then
    connected = nil
    retry_after[url] = vim.uv.now() + 5000
    vim.schedule(function()
      vim.notify(
        "Не удалось получить схему PostgreSQL. Проверьте сервис и доступность psql.",
        vim.log.levels.WARN
      )
    end)
    return finish()
  end
  retry_after[url] = nil

  if not retried and not scoped and #result.matches == 0 and qualified then
    -- Dadbod подгружает колонки в фоне и не умеет обновлять меню Blink.
    local tick = api.nvim_buf_get_changedtick(ctx.bufnr)
    local cancelled = false
    vim.defer_fn(function()
      if cancelled then
        return
      end
      if
        api.nvim_get_current_buf() ~= ctx.bufnr
        or api.nvim_buf_get_changedtick(ctx.bufnr) ~= tick
        or not vim.deep_equal(api.nvim_win_get_cursor(0), ctx.cursor)
      then
        return finish()
      end
      self:get_completions(ctx, callback, true)
    end, 250)
    return function()
      cancelled = true
    end
  end

  local kind = require("blink.cmp.types").CompletionItemKind
  local kinds =
    { T = kind.Class, C = kind.Field, A = kind.Variable, S = kind.Module, F = kind.Function, R = kind.Keyword }
  local range = {
    start = { line = ctx.cursor[1] - 1, character = ctx.cursor[2] - result.width },
    ["end"] = { line = ctx.cursor[1] - 1, character = ctx.cursor[2] },
  }
  local by_label = {}
  local function add(match)
    local label = match.abbr or match.word
    local preferred = relations_first and (match.kind == "T" or match.kind == "S")
      or not relations_first and match.kind == "C"
    local priority = preferred and "0" or "1"
    local index = by_label[label]
    -- Одно имя — одна подсказка. При совпадении с функцией, алиасом или
    -- другой записью каталога оставляем вариант нужного для позиции типа.
    if not index or priority < items[index].sortText then
      local word = match.word
      if interpreted then
        word = word:gsub("\\", "\\\\"):gsub('"', '\\"')
      end
      index = index or #items + 1
      by_label[label] = index
      items[index] = {
        label = label,
        kind = kinds[match.kind],
        detail = match.info,
        sortText = priority,
        textEdit = { range = range, newText = word },
      }
    end
  end
  for _, match in ipairs(result.matches) do
    if not scoped or match.kind ~= "C" then
      add(match)
    end
  end
  if not scoped then
    return finish()
  end

  local cancelled = false
  catalog.get(url, relations, function(columns)
    if cancelled then
      return
    end
    for _, column in ipairs(columns) do
      add({ abbr = column.label, word = column.word, info = column.detail, kind = "C" })
    end
    finish()
  end)
  return function()
    cancelled = true
  end
end

return Source
