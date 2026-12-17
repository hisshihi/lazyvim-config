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

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        gopls = { mason = false }, -- gopls из ~/go/bin, не через Mason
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
      { "<leader>cj", "<cmd>GoTagAdd json<cr>", ft = "go", desc = "Go: add json tags" },
      { "<leader>cJ", "<cmd>GoTagRm json<cr>", ft = "go", desc = "Go: remove json tags" },
      {
        "<leader>ce",
        function()
          local ok, err = pcall(function()
            vim.cmd("GoIfErr")
          end)
          if not ok then
            vim.notify(
              "GoIfErr: ошибка генерации или некорректный контекст",
              vim.log.levels.WARN
            )
          end
        end,
        ft = "go",
        desc = "Go: if err != nil",
      },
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
