return {
  {
    "preiter93/wireman.nvim",
    -- Регистрируем клавишу до загрузки плагина: lazy.nvim подгрузит его по нажатию
    keys = {
      {
        "<leader>kw",
        function()
          require("wireman").toggle()
        end,
        desc = "Wireman: toggle (gRPC-клиент)",
      },
    },
    opts = {
      cmd = "wireman",
      float_opts = { border = "single", width = 0.9, height = 0.8 },
    },
  },
}
