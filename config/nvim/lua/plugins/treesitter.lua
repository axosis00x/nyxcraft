-- Languages LazyVim doesn't install by itself; without its parser a file falls back
-- to Vim's old highlighting. QML and C++ are left out on purpose: their parsers
-- add 0.3 s or more to opening a file, and qmlls and clangd already color them.
return {
  "nvim-treesitter/nvim-treesitter",
  opts = {
    ensure_installed = { "css", "go", "java", "nix", "rust" },
  },
}
