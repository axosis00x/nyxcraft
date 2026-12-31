-- Only the active theme is loaded; lazy.nvim loads the others when they are picked.
return {
  { "folke/tokyonight.nvim", lazy = true },
  {
    "bluz71/vim-moonfly-colors",
    name = "moonfly",
    lazy = true,
    init = function()
      -- Window separators as a thin line, not moonfly's default solid block.
      vim.g.moonflyWinSeparator = 2
    end,
  },
  { "ellisonleao/gruvbox.nvim", lazy = true },
  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = true,
    opts = { transparent_background = false },
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = require("nyxcraft.theme").name() or "tokyonight",
    },
  },
}
