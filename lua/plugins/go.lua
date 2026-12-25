local function run_task(command)
  local root = vim.fs.root(0, { { "Taskfile.yaml", "Taskfile.yml", ".git" } })
  if not root or not (vim.uv.fs_stat(root .. "/Taskfile.yaml") or vim.uv.fs_stat(root .. "/Taskfile.yml")) then
    vim.notify(
      "Taskfile.yaml или Taskfile.yml для текущего файла не найден",
      vim.log.levels.WARN
    )
    return
  end
  Snacks.terminal(command, { cwd = root })
end

local function modify_json_tags(action)
  vim.treesitter.get_parser(0, "go"):parse()
  local node = vim.treesitter.get_node({ ignore_injections = true })
  while node and node:type() ~= "struct_type" do
    if node:type() == "type_spec" or node:type() == "type_alias" then
      node = node:field("type")[1]
      break
    end
    if node:type() == "type_declaration" and node:named_child_count() == 1 then
      node = node:named_child(0):field("type")[1]
      break
    end
    node = node:parent()
  end
  if not node or node:type() ~= "struct_type" then
    vim.notify("Поставьте курсор на Go-структуру или её поле", vim.log.levels.WARN)
    return
  end
  if vim.fn.executable("gomodifytags") == 0 then
    vim.notify("gomodifytags не найден в PATH", vim.log.levels.WARN)
    return
  end

  -- Обрабатываем только выбранную структуру. В JSON-режиме gomodifytags
  -- может обрезать результат, если однострочная структура стала многострочной.
  local prefix = "package p\n\ntype T "
  local source = prefix .. vim.treesitter.get_node_text(node, 0) .. "\n"
  local result = vim
    .system({ "gomodifytags", "-modified", "-file", "buffer.go", "-all", action, "json" }, {
      stdin = ("buffer.go\n%d\n%s"):format(#source, source),
      text = true,
    })
    :wait(3000)
  local output = vim.trim(result.stdout or "")
  if result.code ~= 0 or not vim.startswith(output, prefix .. "struct") or not vim.endswith(output, "}") then
    local message = vim.trim(result.stderr or "")
    vim.notify(
      "gomodifytags: " .. (message ~= "" and message or "не удалось обновить теги"),
      vim.log.levels.ERROR
    )
    return
  end

  local first, col, last, end_col = node:range()
  local indent = vim.fn.getline(first + 1):match("^%s*")
  local lines = vim.split(output:sub(#prefix + 1), "\n")
  for i = 2, #lines do
    if lines[i] ~= "" then
      lines[i] = indent .. lines[i]:gsub("%s+$", "")
    end
  end
  vim.api.nvim_buf_set_text(0, first, col, last, end_col, lines)
end

local function insert_if_err()
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local line = vim.api.nvim_get_current_line()
  local blank = not line:find("%S")
  -- iferr ожидает позицию в байтах с единицы в том же тексте, что и stdin.
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local pos = vim.api.nvim_buf_get_offset(0, row - 1) + #line + 1
  if vim.fn.executable("iferr") == 0 then
    vim.notify("iferr не найден в PATH", vim.log.levels.WARN)
    return
  end
  local result = vim
    .system({ "iferr", "-pos", tostring(pos) }, {
      stdin = lines,
      text = true,
    })
    :wait(1500)

  local indent = line:match("^%s*")
  if blank and indent == "" then
    local previous = lines[vim.fn.prevnonblank(row)] or ""
    indent = previous:match("^%s*") .. (previous:match("{%s*$") and "\t" or "")
  end
  local block = vim.split(vim.trim(result.stdout or ""), "\n")
  if result.code ~= 0 or #block < 3 then
    -- В незавершённой функции Go-парсер может не разобрать файл.
    local parser = vim.treesitter.get_parser(0, "go")
    local tree = parser and parser:parse()[1]
    local node = tree and tree:root():named_descendant_for_range(row - 1, 0, row - 1, 0)
    while node and node:type() ~= "block" do
      node = node:parent()
    end
    if not node then
      vim.notify(
        "iferr: " .. vim.trim(result.stderr or "выберите строку в функции"),
        vim.log.levels.WARN
      )
      return
    end
    block = { "if err != nil {", "\t", "}" }
  end
  for i, part in ipairs(block) do
    block[i] = indent .. part
  end
  local start = blank and row - 1 or row
  vim.api.nvim_buf_set_lines(0, start, row, false, block)
  vim.api.nvim_win_set_cursor(0, { start + 2, #indent + 1 })
end

local function go_code_action()
  if not vim.api.nvim_buf_get_name(0):match("_test%.go$") then
    return vim.lsp.buf.code_action()
  end
  -- gopls предлагает запуск тестов только при явном запросе source.test.
  vim.lsp.buf.code_action({
    context = { only = { "quickfix", "refactor", "source", "gopls", "source.test" } },
  })
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        gopls = {
          mason = false, -- gopls из ~/go/bin, не через Mason
          keys = {
            { "<leader>ca", go_code_action, mode = { "n", "x" }, desc = "Code Action", has = "codeAction" },
          },
        },
      },
    },
  },
  -- Диагностика пакета из каталога ближайшего Go-модуля, с проектным golangci-lint v2.
  {
    "mfussenegger/nvim-lint",
    opts = {
      linters_by_ft = { go = { "golangcilint" } },
      linters = {
        golangcilint = function()
          local tools = require("config.go_tools")
          local bufnr = vim.api.nvim_get_current_buf()
          local filename = vim.api.nvim_buf_get_name(bufnr)
          local root = tools.module_root(bufnr)
          local linter = vim.deepcopy(require("lint.linters.golangcilint"))
          linter.cmd = tools.command(bufnr)
          linter.cwd = root or vim.fs.dirname(filename)
          -- Явные аргументы v2: встроенное определение проверяет версию из PATH,
          -- которая может отличаться от версии выбранного проектного бинарника.
          linter.args = {
            "run",
            "--output.json.path=stdout",
            "--output.text.path=",
            "--output.tab.path=",
            "--output.html.path=",
            "--output.checkstyle.path=",
            "--output.code-climate.path=",
            "--output.junit-xml.path=",
            "--output.teamcity.path=",
            "--output.sarif.path=",
            "--issues-exit-code=0",
            "--show-stats=false",
            "--path-mode=abs",
            root and vim.fs.dirname(filename) or filename,
          }
          local config = tools.lint_config(bufnr)
          if config then
            vim.list_extend(linter.args, { "--config", config })
          end
          return linter
        end,
      },
    },
  },

  -- Запасной goimports группирует свои импорты по пути текущего модуля.
  {
    "stevearc/conform.nvim",
    opts = {
      formatters = {
        goimports = {
          prepend_args = function(_, ctx)
            local module = require("config.go_tools").module_path(ctx.buf)
            return module and { "-local", module } or {}
          end,
        },
      },
    },
  },

  -- Стрелки в gutter, как в GoLand:
  -- ↓ у интерфейса — есть реализации, ↑ у структуры — реализует интерфейс
  {
    "Yu-Leo/gosigns.nvim",
    ft = "go",
    cmd = { "GosignsEnable", "GosignsDisable", "GosignsToggle" },
    opts = {},
  },
  -- Альтернатива (текстом справа от объявления: "implements: Store"):
  -- { "maxandron/goplements.nvim", ft = "go", opts = {} },

  -- Мелкие генерации: теги структур, реализация интерфейса, if err, тесты
  {
    "olexsmir/gopher.nvim",
    ft = "go",
    opts = {},
    keys = {
      {
        "<leader>cj",
        function()
          modify_json_tags("-add-tags")
        end,
        ft = "go",
        desc = "Go: add json tags",
      },
      {
        "<leader>cJ",
        function()
          modify_json_tags("-remove-tags")
        end,
        ft = "go",
        desc = "Go: remove json tags",
      },
      { "<leader>ce", insert_if_err, ft = "go", desc = "Go: if err != nil" },
      { "<leader>cI", ":GoImpl ", ft = "go", desc = "Go: implement interface" },
      { "<leader>cG", "<cmd>GoTestAdd<cr>", ft = "go", desc = "Go: generate test for func" },
    },
  },

  -- Taskfile и pgcli в терминальном сплите
  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>k", nil, desc = "Task / tools" },
      {
        "<leader>kl",
        function()
          run_task("task lint")
        end,
        desc = "task lint",
      },
      {
        "<leader>kf",
        function()
          run_task("task fmt")
        end,
        desc = "task fmt",
      },
      {
        "<leader>kt",
        function()
          run_task("task test")
        end,
        desc = "task test",
      },
      {
        "<leader>kr",
        function()
          run_task("task run")
        end,
        desc = "task run",
      },
      {
        "<leader>kk",
        function()
          run_task("task --list; exec $SHELL")
        end,
        desc = "task --list",
      },
      -- pgs — функция из ~/.zshrc, поэтому через интерактивный zsh
      {
        "<leader>kp",
        function()
          Snacks.terminal({ "zsh", "-ic", "pgs" })
        end,
        desc = "pgcli (pgs)",
      },
      -- lazydocker во float-окне, как lazygit на <leader>gg
      {
        "<leader>kd",
        function()
          Snacks.terminal("lazydocker", { win = { style = "lazygit" } })
        end,
        desc = "lazydocker",
      },
    },
  },
}
