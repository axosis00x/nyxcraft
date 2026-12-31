-- Layout: [mode] file  branch ............ diagnostics  LSP ~ servers  [folder][line:col]
-- Blocks are slanted "/" where they meet each other, and square at the two
-- ends of the line so it sits flush with the window edges.
local function lsp_names()
  local names = {}
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
    if client.name ~= "copilot" then
      table.insert(names, client.name)
    end
  end
  return #names > 0 and ("LSP ~ " .. table.concat(names, ", ")) or ""
end

return {
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options = opts.options or {}
      opts.options.component_separators = ""
      opts.options.section_separators = { left = "", right = "" }
      opts.options.globalstatus = true
      -- A function, so the status line follows theme changes.
      opts.options.theme = require("nyxcraft.theme").statusline
      opts.sections = {
        lualine_a = {
          {
            "mode",
            icon = "",
            -- Square at the window edge, slanted where it meets the next block.
            separator = { left = "", right = "" },
            padding = { left = 1, right = 1 },
          },
        },
        lualine_b = {
          { "filetype", icon_only = true, padding = { left = 1, right = 0 } },
          {
            "filename",
            path = 0,
            symbols = { modified = " ●", readonly = " ", unnamed = "[No Name]", newfile = "[New]" },
            padding = { left = 0, right = 1 },
          },
        },
        lualine_c = {
          { "branch", icon = "", padding = { left = 1, right = 1 } },
        },
        lualine_x = {
          -- Macro recording ("recording @q"), search count, etc. — driven by
          -- noice's status API.
          {
            function()
              return require("noice").api.status.command.get()
            end,
            cond = function()
              return package.loaded["noice"] and require("noice").api.status.command.has()
            end,
            color = function()
              return { fg = Snacks.util.color("Statement") }
            end,
            padding = { left = 0, right = 1 },
          },
          {
            function()
              return require("noice").api.status.mode.get()
            end,
            cond = function()
              return package.loaded["noice"] and require("noice").api.status.mode.has()
            end,
            color = function()
              return { fg = Snacks.util.color("Constant") }
            end,
            padding = { left = 0, right = 1 },
          },
          {
            "diagnostics",
            symbols = { error = "󰅚 ", warn = "󰀪 ", info = " ", hint = "󰌶 " },
            padding = { left = 0, right = 1 },
          },
          {
            lsp_names,
            icon = "",
            color = function()
              return { fg = Snacks.util.color("Function") }
            end,
            padding = { left = 1, right = 1 },
          },
        },
        lualine_y = {
          {
            function()
              return vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
            end,
            icon = "󰉋",
            separator = { left = "", right = "" },
            padding = { left = 1, right = 1 },
          },
        },
        lualine_z = {
          {
            "location",
            icon = "",
            -- Slanted where it meets the folder block, square at the window edge.
            separator = { left = "", right = "" },
            padding = { left = 1, right = 1 },
          },
        },
      }
    end,
  },
}
