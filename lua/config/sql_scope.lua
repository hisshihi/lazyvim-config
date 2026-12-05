local M = {}

local function before_or_at(a_row, a_col, b_row, b_col)
  return a_row < b_row or a_row == b_row and a_col <= b_col
end

local function active_statement(root, row, col)
  local statement
  -- У незаконченного WHERE парсер может вынести хвост в отдельный ERROR.
  -- Берём ближайший предыдущий оператор, но не переходим через `;`.
  for node in root:iter_children() do
    local sr, sc = node:start()
    if not before_or_at(sr, sc, row, col) then
      break
    end
    if node:type() == "statement" then
      statement = node
    elseif node:type() == ";" then
      statement = nil
    end
  end
  if not statement then
    return
  end
  local node = statement:named_descendant_for_range(row, col, row, col)
  while node and node:id() ~= statement:id() do
    if node:type() == "statement" or node:type() == "subquery" then
      return node
    end
    node = node:parent()
  end
  return statement
end

local containers = { from = true, join = true, relation = true, update = true, insert = true }

local function identifier(node, text)
  if not node then
    return
  end
  local value = vim.treesitter.get_node_text(node, text)
  if value ~= "" then
    local quoted = value:match('^"(.*)"$')
    return quoted and quoted:gsub('""', '"') or value:lower()
  end
end

local function collect(node, text, relations)
  for child in node:iter_children() do
    local kind = child:type()
    if containers[kind] then
      collect(child, text, relations)
    elseif kind == "object_reference" then
      local name = identifier(child:field("name")[1], text)
      if name then
        relations[#relations + 1] = {
          name = name,
          schema = identifier(child:field("schema")[1], text),
          database = identifier(child:field("database")[1], text),
          alias = identifier(node:field("alias")[1], text),
        }
      end
    end
  end
end

function M.relations(lines, row, col, after_dot)
  local text = table.concat(lines, "\n")
  if after_dot then
    -- Иначе незаконченный `c.` перед FROM может поглотить имя таблицы при разборе.
    local offset = #table.concat(lines, "\n", 1, row - 1) + (row > 1 and 1 or 0) + col
    text = text:sub(1, offset) .. "_nvim_completion" .. text:sub(offset + 1)
  end
  local tree = vim.treesitter.get_string_parser(text, "sql"):parse()[1]
  local statement = tree and active_statement(tree:root(), row - 1, col)
  local relations = {}
  if statement then
    collect(statement, text, relations)
  end
  return relations
end

return M
