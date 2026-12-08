return {
  {
    "mg979/vim-visual-multi",
    branch = "master",
    keys = {
      { "<C-n>", mode = { "n", "x" }, desc = "Find next and select" },
      { "<C-s>", mode = { "n", "x" }, desc = "Add cursor to selection" },
      { "n", mode = "x", desc = "Find next" },
      { "N", mode = "x", desc = "Find previous" },
      { "[", "<Plug>(VM-Add-Cursor-At-Pos)", desc = "Add cursor at position" },
    },
  },
}
