local M = {}
local cache = {}

-- На сервер уходит только запрос метаданных. Имена передаются как JSON-значение,
-- а не как SQL; to_regclass учитывает search_path для неквалифицированных имён.
local query = [[
WITH refs AS (
  SELECT *, CASE WHEN "database" IS NULL OR "database" = current_database()
    THEN pg_catalog.to_regclass(CASE WHEN "schema" IS NULL THEN format('%I', name)
      ELSE format('%I.%I', "schema", name) END) END AS oid
  FROM jsonb_to_recordset(:'refs'::jsonb) AS r(name text, "schema" text, "database" text)
)
SELECT COALESCE(jsonb_agg(jsonb_build_object(
  'label', a.attname, 'word', quote_ident(a.attname), 'detail', format('%I.%I', n.nspname, c.relname)
) ORDER BY n.nspname, c.relname, a.attnum), '[]'::jsonb)
FROM (SELECT DISTINCT oid FROM refs WHERE oid IS NOT NULL) r
JOIN pg_catalog.pg_class c ON c.oid = r.oid
JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
JOIN pg_catalog.pg_attribute a ON a.attrelid = c.oid
WHERE a.attnum > 0 AND NOT a.attisdropped
  AND pg_catalog.has_column_privilege(c.oid, a.attnum, 'SELECT, INSERT, UPDATE, REFERENCES');
]]

function M.get(url, relations, callback)
  local refs = {}
  local seen = {}
  for _, r in ipairs(relations) do
    local key = vim.json.encode({ r.database or "", r.schema or "", r.name })
    if not seen[key] then
      seen[key] = true
      refs[#refs + 1] = { name = r.name, schema = r.schema, database = r.database }
    end
  end
  local keys = vim.tbl_keys(seen)
  table.sort(keys)
  local key = url .. "\n" .. table.concat(keys, "\n")
  local entry = cache[key]
  if entry and entry.waiters then
    entry.waiters[#entry.waiters + 1] = callback
    return
  end
  if entry and entry.expires > vim.uv.now() then
    callback(entry.columns)
    return
  end
  entry = { waiters = { callback } }
  cache[key] = entry
  local function finish(columns, ttl)
    local waiters = entry.waiters
    entry.waiters = nil
    entry.columns = columns
    entry.expires = vim.uv.now() + ttl
    for _, waiter in ipairs(waiters) do
      waiter(columns)
    end
  end
  local ok = pcall(
    vim.system,
    {
      "psql",
      "-XwAtq",
      "-v",
      "ON_ERROR_STOP=1",
      "--dbname",
      url,
      "-v",
      "refs=" .. vim.json.encode(refs),
      "-f",
      "-",
    },
    { stdin = query, text = true, timeout = 8000 },
    vim.schedule_wrap(function(result)
      local parsed, columns = pcall(vim.json.decode, result.stdout or "")
      if result.code == 0 and parsed and type(columns) == "table" then
        finish(columns, 60000)
      else
        finish({}, 5000)
      end
    end)
  )
  if not ok then
    finish({}, 5000)
  end
end

return M
