local gopher = { glyph = "", hl = "GoFileIcon" }
local blood = { glyph = "", hl = "BloodFileIcon" }
local goColor = "#02ACC1"
local bloodColor = "#DC1F3A"

return {
  {
    "nvim-mini/mini.icons",
    opts = {
      file = {
        [".go-version"] = gopher,
        ["go.mod"] = gopher,
        ["go.sum"] = gopher,
        ["go.work"] = gopher,
        ["go.work.sum"] = gopher,
      },
      extension = { go = gopher, blood = blood },
      filetype = {
        go = gopher,
        gomod = gopher,
        gosum = gopher,
        gowork = gopher,
        gotmpl = gopher,
        blood = blood,
      },
    },
  },
  {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = {
      custom_highlights = {
        GoFileIcon = { fg = goColor },
        BloodFileIcon = { fg = bloodColor },
      },
    },
  },
  {
    "folke/snacks.nvim",
    opts = {
      lazygit = {
        config = {
          gui = {
            customIcons = {
              extensions = {
                [".blood"] = { icon = blood.glyph, color = bloodColor },
              },
              filenames = {
                [".go-version"] = { icon = gopher.glyph, color = goColor },
                ["go.work.sum"] = { icon = gopher.glyph, color = goColor },
              },
            },
          },
        },
      },
    },
  },
}
