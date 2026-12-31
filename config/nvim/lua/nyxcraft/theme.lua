-- The active theme. apply-theme.sh writes the colorscheme's name to
-- theme_name.txt; open editors follow it.
local M = {}

local dir = vim.fn.stdpath("config")
local file = "theme_name.txt"

-- Status line colors for colorschemes that aren't built from one of our palettes
-- and shouldn't use lualine's own.
local palettes = {
  gruvbox = {
    bg = "#1d2021",
    bg_float = "#1d2021",
    bg_highlight = "#3c3836",
    fg = "#ebdbb2",
    fg_dark = "#d5c4a1",
    comment = "#a89984",
    modes = {
      normal = "#83a598",
      insert = "#b8bb26",
      visual = "#d3869b",
      replace = "#fb4934",
      command = "#fabd2f",
    },
  },
}

function M.name()
  local f = io.open(dir .. "/" .. file, "r")
  if not f then
    return nil
  end
  local name = vim.trim(f:read("*a"))
  f:close()
  return name ~= "" and name or nil
end

-- Watches the folder, not the file: that survives the file being replaced and
-- works before it exists.
function M.watch()
  local timer = assert(vim.uv.new_timer())
  M.watcher = assert(vim.uv.new_fs_event())
  M.watcher:start(dir, {}, function(err, changed)
    if err or changed ~= file then
      return
    end
    -- One write sends several events, and the first may see an empty file.
    timer:start(
      50,
      0,
      vim.schedule_wrap(function()
        local name = M.name()
        if name then
          pcall(vim.cmd.colorscheme, name)
        end
      end)
    )
  end)
end

-- lualine's theme for the current colorscheme.
function M.statusline()
  local name = vim.g.colors_name
  local p = palettes[name] or require("nyxcraft.highlights").palettes[name]
  if not p then
    return "auto"
  end

  local modes = p.modes or { normal = p.purple, insert = p.green, visual = p.blue, replace = p.red, command = p.yellow }
  local dim = { fg = p.comment, bg = p.bg_float }
  local theme = { inactive = { a = dim, b = dim, c = dim } }
  for mode, color in pairs(modes) do
    theme[mode] = {
      a = { fg = p.bg, bg = color, gui = "bold" },
      b = { fg = p.fg, bg = p.bg_highlight },
      c = { fg = p.fg_dark, bg = p.bg_float },
    }
  end
  return theme
end

return M
