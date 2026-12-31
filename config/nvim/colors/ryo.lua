-- ryo: AMOLED black colorscheme, palette shared with kitty/tmux/btop/hyprland's ryo theme

require("nyxcraft.highlights").load("ryo", {
  bg = "#050608", -- matches themes/ryo/kitty.conf `background` exactly
  bg_float = "#0a0a10",
  bg_highlight = "#101018",
  bg_visual = "#181822",
  bg_search = "#22222e",
  border = "#233240",

  fg = "#eef5f7",
  fg_dark = "#c9d1d9",
  fg_dim = "#9fb4c4",
  comment = "#566678",
  disabled = "#2c3a46",

  blue = "#29c4d9",
  blue2 = "#7aa2f7",
  cyan = "#29c4d9",
  teal = "#2ecc76",
  green = "#2ecc76",
  purple = "#c9a8dc",
  magenta = "#d6bcfa",
  red = "#dd3f66",
  orange = "#d99a2b",
  yellow = "#f5c97f",

  -- The mode block of the status line.
  modes = {
    normal = "#bb9af7",
    insert = "#8ff0c7",
    visual = "#8bd5ff",
    replace = "#f7768e",
    command = "#f5c97f",
  },

  -- Colors 0-15 of :terminal, the same as kitty's.
  terminal = {
    "#0b0d10",
    "#dd3f66",
    "#2ecc76",
    "#d99a2b",
    "#29c4d9",
    "#c9a8dc",
    "#8ff0c7",
    "#c9d1d9",
    "#4b5563",
    "#ff91a7",
    "#6ee89b",
    "#f0be62",
    "#71dbe8",
    "#d6bcfa",
    "#b1f5d9",
    "#ffffff",
  },
})
