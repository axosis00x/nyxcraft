-- monochrome: greys only, palette shared with kitty's monochrome theme

require("nyxcraft.highlights").load("monochrome", {
  bg = "#232323", -- matches themes/monochrome/kitty.conf `background` exactly
  bg_float = "#1c1c1c",
  bg_highlight = "#2f2f2f",
  bg_visual = "#484848",
  bg_search = "#484848",
  border = "#5a5a5a",

  fg = "#d6d6d6",
  fg_dark = "#bcbcbc",
  fg_dim = "#9e9e9e",
  comment = "#858585",
  disabled = "#5a5a5a",

  blue = "#e6e6e6",
  blue2 = "#c4c4c4",
  cyan = "#a8a8a8",
  teal = "#cfcfcf",
  green = "#a0a0a0",
  purple = "#b0b0b0",
  magenta = "#bcbcbc",
  red = "#c98a8a", -- the one color, so errors stand out
  orange = "#c0c0c0",
  yellow = "#d0d0d0",

  -- Colors 0-15 of :terminal, the same as kitty's.
  terminal = {
    "#3a3a3a",
    "#9a9a9a",
    "#a0a0a0",
    "#bcbcbc",
    "#9a9a9a",
    "#b0b0b0",
    "#a8a8a8",
    "#d6d6d6",
    "#3a3a3a",
    "#9a9a9a",
    "#a0a0a0",
    "#bcbcbc",
    "#9a9a9a",
    "#b0b0b0",
    "#a8a8a8",
    "#9e9e9e",
  },
})
