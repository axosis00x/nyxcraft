return {
  { "mrcjkb/rustaceanvim", lazy = false },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- These come from Nix, so Mason doesn't install them.
        qmlls = { mason = false },
        gopls = { mason = false },
        clangd = { mason = false },
        vtsls = {},
      },
    },
  },
}
