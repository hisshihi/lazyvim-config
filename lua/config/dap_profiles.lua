-- DAP профили для Go-проектов
-- Определи свои профили с путями к main.go и env-переменными

return {
  -- Пример профиля
  {
    name = "oauth",
    dir = "cmd/oauth",
    env = { DEV_MODE = "1", LOG_LEVEL = "debug" },
    args = {},
  },
  {
    name = "api",
    dir = "cmd/api",
    env = { DEV_MODE = "1", LOG_LEVEL = "debug" },
    args = {},
  },
  -- {
  --   name = "worker",
  --   dir = "${workspaceFolder}/cmd/worker",
  --   env = { DEBUG = "1" },
  --   args = {},
  -- },

  -- Добавь свои профили сюда в этом формате:
  -- {
  --   name = "название_профиля",
  --   dir = "${workspaceFolder}/cmd/путь/к/main",
  --   env = { VAR1 = "value1", VAR2 = "value2" },
  --   args = {},
  -- },
}
