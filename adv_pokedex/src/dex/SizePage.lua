-- The Pokemon beside the player, as large as the games compare them.  Over
-- the whole screen, from the INFO tab.  A model says where the ground is
-- (Skins.lua's `size`): { x, w, floor, y, mon } with a scene from `y`, or none; `mon`,
-- where the Pokemon is when it is not the usual.
local SizePage = {}

-- A picture's side, and the row of it where the floor is (Ground.lua).
local SIDE, FLOOR = 64, 60
local SKY, HILL, GRASS, TREE = { 168, 224, 248 }, { 120, 192, 112 }, { 88, 168, 80 }, { 56, 128, 64 }
-- Where each one is, in parts of the width.
local MON, PLAYER = 0.32, 0.74

-- A meadow as wide as it has to be.
local function meadow(ui, view, at)
  local G, setColor, line = love.graphics, view.device.setColor, at.floor - 9
  view.within(at.x, at.y, at.w, at.floor - at.y + 9, function()
    ui.box(SKY, at.x, at.y, at.w, line - at.y)
    for i, cloud in ipairs({ { 0.1, 10, 22 }, { 0.5, 20, 30 }, { 0.84, 7, 20 } }) do
      ui.box(ui.WHITE, at.x + math.floor(at.w * cloud[1]), at.y + cloud[2], cloud[3], 5, 2)
      ui.box(ui.WHITE, at.x + math.floor(at.w * cloud[1]) + 5, at.y + cloud[2] - 3, cloud[3] - 12 + i, 5, 2)
    end
    setColor(HILL)
    for i = 0, 5 do G.circle("fill", at.x + i * 46 - 4, line + 12, 24 + i * 7 % 11) end
    ui.box(GRASS, at.x, line, at.w, 20)
    setColor(TREE)
    for i = 0, math.floor(at.w / 13) do
      local x, foot = at.x + 2 + i * 13, line + 5 + i % 2 * 8
      G.polygon("fill", x, foot, x + 3, foot - 5, x + 6, foot)
    end
  end)
end

-- The games' numbers are 256 for a picture as it is, more for a smaller one.
function SizePage.scale(number)
  number = tonumber(number) or 256
  return number > 0 and 256 / number or 1
end

local function shadow(x, y, w)
  love.graphics.setColor(0, 0, 0, 0.32)
  love.graphics.ellipse("fill", x, y, math.max(4, w), math.max(2, math.min(4, w * 0.2)))
  love.graphics.setColor(1, 1, 1, 1)
end

-- `size` = { mon, player: their scales, picture, name, height, weight }.
function SizePage.draw(ui, view, at, size)
  if at.y then meadow(ui, view, at) end
  local G, floor = love.graphics, at.floor
  local ink, soft = view.theme.ink or ui.INK, view.theme.soft or view.theme.mid
  local left, right = at.x + math.floor(at.w * (at.mon or MON)), at.x + math.floor(at.w * PLAYER)
  local ground = ui.ground(view.species)
  shadow(left, floor, ground.w * size.mon)
  G.push()
  G.translate(left, floor)
  G.scale(size.mon)
  ui.picture(view.species, -math.floor(ground.x), ground.down - FLOOR)
  G.pop()
  if size.picture then
    shadow(right, floor, 16 * size.player)
    G.draw(size.picture, right, floor, 0, size.player, size.player, SIDE / 2, SIDE)
  end
  view.device.middle(ui, view.name, left, floor + 9, ink)
  view.device.middle(ui, size.height .. "  " .. size.weight, left, floor + 19, soft)
  view.device.middle(ui, size.name, right, floor + 9, ink)
end

return SizePage
