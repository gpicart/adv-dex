-- The field notebook, a model of the new Pokedex: paper on rings, a tab of
-- colour for each page, and the Pokemon in photos of where they live.
local Notebook = {}

local WHITE, DARK = { 255, 255, 255 }, { 40, 24, 16 }
local COVER, PAPER, RULE = { 120, 72, 44 }, { 246, 232, 198 }, { 222, 200, 156 }
Notebook.PAPER, Notebook.RULE = PAPER, RULE
Notebook.PEN, Notebook.PENCIL, Notebook.RED = { 48, 40, 72 }, { 132, 104, 80 }, { 200, 56, 48 }
Notebook.MARKS = {
  INFO = { 216, 72, 64 }, WHERE = { 72, 160, 88 }, STATS = { 64, 120, 208 }, EVO = { 232, 152, 48 },
  MOVES = { 152, 88, 184 },
}

-- What the shared parts (the filters) take; the same in every game.
function Notebook.theme()
  return { shell = Notebook.MARKS.INFO, dark = { 92, 55, 34 }, mid = Notebook.RED, light = RULE, page = PAPER,
    row = { 236, 218, 178 }, rim = { 206, 180, 132 }, guest = Notebook.RED,
    faint = { 196, 172, 130 }, glass = { 252, 248, 232 } }
end

-- One side of a coloured tab at the paper's right edge.
function Notebook.mark(ui, view, rgb, y, w, h)
  local mix = view.device.mix
  ui.box(mix(rgb, DARK, 0.4), 206, y + 1, w + 1, h, 3)
  ui.box(rgb, 206, y, w, h, 3)
  ui.box(mix(rgb, WHITE, 0.35), 208, y + 1, w - 4, 1)
end

-- The cover under the paper; the tabs go on it.
function Notebook.binding(ui, view)
  local mix = view.device.mix
  ui.box(COVER, 0, 0, 240, 160)
  ui.box(mix(COVER, DARK, 0.35), 0, 0, 240, 2)
  ui.box(mix(COVER, DARK, 0.35), 0, 158, 240, 2)
  for y = 5, 152, 6 do ui.box(mix(COVER, WHITE, 0.3), 2, y, 1, 3) end
end

-- `w` wide: to its tabs, or to the edge on a page without them.
function Notebook.paper(ui, view, w)
  local mix = view.device.mix
  w = w or 201
  ui.box(mix(PAPER, DARK, 0.35), 12, 5, w + 1, 152, 2)
  ui.box(mix(PAPER, DARK, 0.12), 12, 4, w, 151, 2)
  ui.box(PAPER, 11, 3, w, 150, 2)
  for y = 12, 148, 17 do
    ui.box(mix(PAPER, DARK, 0.55), 15, y + 1, 4, 4, 2)
    ui.box({ 96, 100, 116 }, 5, y, 12, 4, 2)
    ui.box({ 208, 212, 224 }, 6, y + 1, 10, 1)
  end
end

-- The name, underlined by hand, the number and the caught mark.
function Notebook.title(ui, view, name, number, caught, rgb)
  ui.text(name, 24, 4, Notebook.PEN)
  local w = ui.width(name)
  ui.box(rgb, 24, 20, w, 1)
  ui.box(rgb, 27, 21, w + 6, 1)
  ui.textTo(192, ("No%03d"):format(number), 5, Notebook.PENCIL)
  if caught then view.device.ball(ui, view.icons, 197, 8) end
end

-- A page without tabs, for the filters (Filters.lua) and the size; `word` at
-- its right.
function Notebook.sheet(ui, view, title, word)
  Notebook.binding(ui, view)
  Notebook.paper(ui, view, 225)
  local w = ui.width(title)
  ui.text(title, 24, 3, Notebook.PEN)
  ui.box(Notebook.RED, 24, 18, w, 1)
  ui.box(Notebook.RED, 27, 19, w + 6, 1)
  ui.textTo(230, word, 4, Notebook.PENCIL)
end

-- Everything of an entry but its page (NotebookPages.lua).
function Notebook.draw(ui, view)
  Notebook.binding(ui, view)
  for i, name in ipairs(view.tabs) do
    local on, y = name == view.tab, 8 + (i - 1) * 29
    Notebook.mark(ui, view, Notebook.MARKS[name], y, on and 30 or 23, 26)
    ui.drawing({ rows = view.marks.TABS[name], ink = { w = ui.WHITE } }, on and 221 or 216, y + 8)
  end
  Notebook.paper(ui, view)
  local rgb = Notebook.MARKS[view.tab]
  Notebook.title(ui, view, view.name, view.number, view.caught, rgb)
  if view.fresh then view.device.fresh(ui, 32 + ui.width(view.name), 7) end
  ui.textTo(160, view.tab, 5, view.device.mix(rgb, DARK, 0.2))
end

local SCENES = {}

function SCENES.cave(ui, x, y, w, h)
  ui.box({ 72, 56, 64 }, x, y, w, h)
  love.graphics.setColor(48 / 255, 36 / 255, 48 / 255, 1)
  for i = 0, 5 do
    love.graphics.polygon("fill", x + i * 13 - 4, y, x + i * 13 + 8, y, x + i * 13 + 2, y + 8 + (i * 7) % 9)
  end
  ui.box({ 112, 88, 80 }, x, y + h - 14, w, 14)
  ui.box({ 136, 108, 92 }, x, y + h - 14, w, 2)
end

function SCENES.water(ui, x, y, w, h)
  ui.box({ 152, 216, 248 }, x, y, w, h)
  ui.box(ui.WHITE, x + 6, y + 8, 16, 4, 2)
  ui.box(ui.WHITE, x + 38, y + 14, 20, 4, 2)
  local deep = math.min(26, math.floor(h / 2))
  ui.box({ 56, 128, 216 }, x, y + h - deep, w, deep)
  for i = 0, 3 do
    for j = 0, math.floor(deep / 8) - 1 do
      ui.box({ 136, 192, 248 }, x + 4 + i * 17 + j * 5, y + h - deep + 4 + j * 8, 8, 1)
    end
  end
end

function SCENES.land(ui, x, y, w, h)
  local G = love.graphics
  ui.box({ 168, 224, 248 }, x, y, w, h)
  G.setColor(120 / 255, 192 / 255, 112 / 255, 1)
  G.circle("fill", x + 14, y + h - 6, math.min(24, h / 2))
  G.circle("fill", x + 52, y + h - 2, math.min(28, h / 2))
  ui.box({ 88, 168, 80 }, x, y + h - math.min(16, h / 3), w, 16)
  G.setColor(56 / 255, 128 / 255, 64 / 255, 1)
  for i = 0, 8 do
    local foot = y + h - 8 + (i % 2) * 4
    G.polygon("fill", x + i * 8, foot, x + i * 8 + 3, foot - 7, x + i * 8 + 6, foot)
  end
end

function SCENES.floor(ui, x, y, w, h)
  ui.box({ 216, 200, 176 }, x, y, w, h)
  for j = 0, 4 do
    for i = 0, 5 do ui.box({ 200, 180, 152 }, x + i * 14 + (j % 2) * 7 - 7, y + j * 9, 13, 8) end
  end
  ui.box({ 160, 120, 88 }, x, y + h - 14, w, 14)
  ui.box({ 184, 144, 104 }, x, y + h - 14, w, 2)
end

local SCENE_OF = { land = "land", cave = "cave", floor = "floor", water = "water", old = "water", good = "water",
  super = "water", rocks = "cave" }

-- The scene of a Pokemon by its WHERE rows: the one with more of them.
function Notebook.sceneOf(rows)
  local count, best = {}, nil
  for _, row in ipairs(rows) do
    local scene = SCENE_OF[row.icon]
    if scene then
      count[scene] = (count[scene] or 0) + 1
      if not best or count[scene] > count[best] then best = scene end
    end
  end
  return best or "land"
end

-- A scene cut at its edges.  `scissor` counts in the canvas' own pixels, so
-- it goes through the transform the engine draws the screen with.
function Notebook.scene(ui, name, x, y, w, h)
  local G = love.graphics
  local left, top = G.transformPoint(x, y)
  local right, bottom = G.transformPoint(x + w, y + h)
  local was = { G.getScissor() }
  G.intersectScissor(left, top, math.max(0, right - left), math.max(0, bottom - top))
  SCENES[name](ui, x, y, w, h)
  if was[1] then G.setScissor(unpack(was)) else G.setScissor() end
end

-- A photo held with tape: the 64x64 picture whole, on a print of `w` inside a
-- white edge of `edge`.
function Notebook.photo(ui, view, species, x, y, w, edge)
  local G, wide, tall = love.graphics, w + 2 * edge, 64 + 2 * edge
  ui.box(view.device.mix(PAPER, DARK, 0.3), x + 2, y + 2, wide, tall)
  ui.box({ 252, 252, 248 }, x, y, wide, tall)
  Notebook.scene(ui, view.sceneOf(species), x + edge, y + edge, w, 64)
  local middle = x + wide / 2
  G.setColor(248 / 255, 232 / 255, 136 / 255, 0.85)
  G.polygon("fill", middle - 12, y - 3, middle + 12, y - 5, middle + 13, y + 2, middle - 11, y + 4)
  ui.stand(species, x + math.floor((wide - 64) / 2), y + edge,
    { shade = DARK, alpha = 0.3, unseen = view.state(species) == "unseen", away = view.away })
end

return Notebook
