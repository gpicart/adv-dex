-- The STATS tab: the six base stats on a hexagon, and what breeding and
-- catching ask.
local StatsPage = {}

local X, Y, RADIUS, FULL = 162, 74, 36, 140
-- Clockwise from the top; `x`, `y` where its label goes.
local STATS = {
  { "HP", "hp", { 56, 152, 72 }, 162, 22, true }, { "ATK", "atk", { 208, 64, 48 }, 212, 46 },
  { "DEF", "def", { 200, 120, 16 }, 212, 82 }, { "SPE", "spe", { 24, 136, 152 }, 162, 110, true },
  { "S.DEF", "spd", { 128, 72, 184 }, 112, 82 }, { "S.ATK", "spa", { 64, 96, 208 }, 112, 46 },
}

-- The hexagon's corners, each at `far(i)` (0 to 1) of the way out.
local function corners(far)
  local out = {}
  for i = 1, #STATS do
    local angle, r = -math.pi / 2 + (i - 1) * math.pi / 3, RADIUS * far(i)
    out[#out + 1], out[#out + 2] = X + math.cos(angle) * r, Y + math.sin(angle) * r
  end
  return out
end

local function web(view)
  local G, theme, outer = love.graphics, view.theme, corners(function() return 1 end)
  view.device.setColor(theme.row)
  G.polygon("fill", outer)
  view.device.setColor(theme.rim)
  for _, share in ipairs({ 1, 0.66, 0.33 }) do G.polygon("line", corners(function() return share end)) end
  for i = 1, #outer, 2 do G.line(X, Y, outer[i], outer[i + 1]) end
end

-- In slices from the middle, because a lopsided one is not convex.
local function shape(view, stats)
  local G, rgb = love.graphics, view.theme.shell
  local points = corners(function(i) return math.min(1, stats[STATS[i][2]] / FULL) end)
  G.setColor(rgb[1] / 255, rgb[2] / 255, rgb[3] / 255, 0.6)
  for i = 1, #points, 2 do
    local j = i + 2 > #points and 1 or i + 2
    G.polygon("fill", X, Y, points[i], points[i + 1], points[j], points[j + 1])
  end
  view.device.setColor(view.theme.mid)
  G.polygon("line", points)
end

local function labels(ui, view, stats)
  local middle = view.device.middle
  for _, stat in ipairs(STATS) do
    local name, key, rgb, x, y, inline = unpack(stat, 1, 6)
    if inline then
      middle(ui, name .. " " .. stats[key], x, y, rgb)
    else
      middle(ui, name, x, y - 6, rgb)
      middle(ui, tostring(stats[key]), x, y + 4, ui.INK)
    end
  end
end

function StatsPage.draw(ui, view, facts)
  local style = love.graphics.getLineStyle()
  love.graphics.setLineStyle("rough")
  web(view)
  shape(view, facts.stats)
  love.graphics.setLineStyle(style)
  labels(ui, view, facts.stats)
  ui.box(view.theme.row, 88, 122, 148, 22, 2)
  ui.text("TOTAL " .. facts.total, 92, 121, ui.INK, true)
  ui.textTo(233, "CATCH " .. facts.catch, 121, ui.INK)
  ui.text(facts.gender, 92, 131, view.theme.mid, true)
  ui.textTo(233, facts.eggs, 131, view.theme.mid)
end

return StatsPage
