-- ┌─┐┌┐┌┬┌┬┐┌─┐┌┬┐┬┌─┐┌┐┌┌─┐
-- ├─┤│││││││├─┤ │ ││ ││││└─┐
-- ┴ ┴┘└┘┴┴ ┴┴ ┴ ┴ ┴└─┘┘└┘└─┘

hl.animation({ leaf = "layers", enabled = false })
hl.animation({ leaf = "fadeLayers", enabled = false })

local ok, orientation = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/barorientation.lua")
if not ok then
    orientation = "horizontal"
end
if orientation == "horizontal" then
    require("modules.animations.horizontal")
else
    require("modules.animations.vertical")
end
