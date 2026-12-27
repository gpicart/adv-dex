-- The dark model of the new Pokedex: the night behind, a slash in the
-- colours of its types, and the Pokemon twice its size.
local Dark = {}

local WHITE, BLACK = { 255, 255, 255 }, { 14, 16, 32 }
local NIGHT, DUSK = { 22, 24, 46 }, { 44, 48, 88 }
local GREY = { 112, 118, 152 }
Dark.SOFT, Dark.BLACK = { 176, 184, 216 }, BLACK
Dark.SHADE = { 0, 0, 0, 0.45 }
Dark.GUEST = { 248, 176, 88 }
-- How bright the Pokemon is behind each page; EVO has no room for it.
local BEHIND = { INFO = 1, STATS = 0.6, WHERE = 0.38, MOVES = 0.38 }

-- What the shared parts (the filters) take; the same in every game.
function Dark.theme()
  return { shell = { 88, 96, 168 }, dark = BLACK, mid = Dark.GUEST, light = Dark.SOFT, page = NIGHT, row = DUSK,
    rim = { 64, 70, 118 }, ink = WHITE, soft = Dark.SOFT, faint = { 84, 90, 130 }, glass = BLACK, ring = GREY }
end

local function color(rgb, alpha) love.graphics.setColor(rgb[1] / 255, rgb[2] / 255, rgb[3] / 255, alpha or 1) end

-- A see-through box.
function Dark.pane(x, y, w, h, rgb, alpha)
  color(rgb or BLACK, alpha or 0.78)
  love.graphics.rectangle("fill", x, y, w, h, 3, 3)
end

-- Its colours: { main, second, light }, greys for one not seen.
function Dark.accent(device, types)
  if not types then return { main = GREY, second = GREY, light = device.mix(GREY, WHITE, 0.35) } end
  local first = types[1] == 0 and types[2] or types[1]
  local main = device.typeColor(first)
  return { main = main, second = device.typeColor(first == types[1] and types[2] or types[1]),
    light = device.mix(main, WHITE, 0.35) }
end

local function slash(x, w, rgb, alpha)
  color(rgb, alpha)
  love.graphics.polygon("fill", x + 60, 0, x + 60 + w, 0, x + w, 160, x, 160)
end

-- The night, and the slash as bright as `light`.
function Dark.night(ui, view, accent, light)
  local mix = view.device.mix
  for i = 0, 39 do ui.box(mix(NIGHT, DUSK, i / 39), 0, i * 4, 240, 4) end
  local second = mix(accent.second, WHITE, 0.1)
  slash(112, 150, mix(accent.main, BLACK, 0.25), light)
  slash(112, 6, accent.light, light)
  slash(196, 10, second, light)
  slash(212, 4, second, light)
  color(WHITE, 0.05)
  for y = 24, 140, 12 do
    for x = 6, 110, 12 do love.graphics.rectangle("fill", x, y, 1, 1) end
  end
end

-- The picture at 128x128, `light` 1 as it is and less darker; `away`, only
-- its shadow.
function Dark.big(ui, species, light, unseen, away)
  local G = love.graphics
  G.push()
  G.translate(112, 18)
  G.scale(2, 2)
  ui.stand(species, 0, 0, { shade = light == 1 and BLACK, alpha = 0.35, unseen = unseen, light = light, away = away })
  G.pop()
end

-- The name's strip, over whatever is behind.
function Dark.head(ui, view, accent, name, number, caught)
  color(BLACK, 0.75)
  love.graphics.rectangle("fill", 0, 0, 240, 18)
  ui.box(accent.main, 0, 18, 240, 2)
  ui.text(name, 8, 1, WHITE)
  if number then ui.textTo(218, ("No%03d"):format(number), 2, accent.light) end
  if caught then view.device.ball(ui, view.icons, 224, 5) end
end

-- What is behind the filters (Filters.lua), in the colour of the type picked.
function Dark.filters(ui, view, title)
  local roster = view.roster
  local def = roster.env.typeNames[roster.pick.type - 1]
  local accent = Dark.accent(view.device, def and { def[1], def[1] })
  Dark.night(ui, view, accent, def and 0.6 or 0.35)
  color(BLACK, 0.75)
  love.graphics.rectangle("fill", 0, 0, 240, 18)
  ui.box(accent.main, 0, 18, 240, 2)
  ui.text(title, 8, 1, WHITE)
  ui.textTo(234, "SELECT CLEAR", 2, Dark.SOFT)
end

-- One word of the foot, lit or not, on `w` from `x`.
function Dark.word(ui, view, text, x, w, lit)
  if lit then ui.box(lit, x + 1, 146, w - 2, 13, 3) end
  view.device.middle(ui, text, x + math.floor(w / 2), 146, lit and WHITE or Dark.SOFT, false, lit and Dark.SHADE)
end

-- Everything of an entry but its page (DarkPages.lua).
function Dark.draw(ui, view)
  local accent = Dark.accent(view.device, view.types)
  view.accent = accent
  Dark.night(ui, view, accent, view.tab == "INFO" and 1 or 0.5)
  if BEHIND[view.tab] then Dark.big(ui, view.species, BEHIND[view.tab], false, view.away) end
  Dark.head(ui, view, accent, view.name, view.number, view.caught)
  if view.fresh then view.device.fresh(ui, 16 + ui.width(view.name), 3) end
  ui.box(BLACK, 0, 145, 240, 15)
  for i, name in ipairs(view.tabs) do
    Dark.word(ui, view, name, (i - 1) * 48, 48, name == view.tab and accent.main)
  end
end

return Dark
