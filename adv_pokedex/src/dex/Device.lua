-- The new Pokedex's look: the device opened, in the colour of the game being
-- played.  The Pokemon stays on its left half; the tabs' page is the right.
local Device = {}

local WHITE, BLACK = { 255, 255, 255 }, { 16, 18, 34 }
local COLORS = {
  emerald = { 32, 152, 96 }, ruby = { 200, 48, 56 }, sapphire = { 48, 96, 200 }, firered = { 224, 88, 40 },
  leafgreen = { 104, 168, 56 },
}
local LAMPS = { { 232, 64, 56 }, { 248, 208, 64 }, { 96, 208, 96 } }
local PAPER, TEXT_SHADE, CHIP_SHADE = { 252, 246, 224 }, { 0, 0, 0, 0.45 }, { 0, 0, 0, 0.4 }
local TAB_X, TAB_ON, TAB_OFF, TAB_GAP = 86, 56, 22, 2

-- By the engine's type number; Advance Fairy registers Fairy as 18.
Device.TYPES = {
  [0] = { "NORMAL", 168, 168, 120 }, { "FIGHT", 192, 48, 40 }, { "FLYING", 168, 144, 240 },
  { "POISON", 160, 64, 160 }, { "GROUND", 224, 192, 104 }, { "ROCK", 184, 160, 56 },
  { "BUG", 168, 184, 32 }, { "GHOST", 112, 88, 152 }, { "STEEL", 184, 184, 208 },
  { "???", 104, 160, 144 }, { "FIRE", 240, 128, 48 }, { "WATER", 104, 144, 240 },
  { "GRASS", 120, 200, 80 }, { "ELECTR", 248, 208, 48 }, { "PSYCHC", 248, 88, 136 },
  { "ICE", 152, 216, 216 }, { "DRAGON", 112, 56, 248 }, { "DARK", 112, 88, 72 },
  { "FAIRY", 238, 153, 172 },
}

function Device.mix(a, b, share)
  return { a[1] + (b[1] - a[1]) * share, a[2] + (b[2] - a[2]) * share, a[3] + (b[3] - a[3]) * share }
end
local mix = Device.mix

function Device.typeColor(id)
  local def = Device.TYPES[id] or Device.TYPES[9]
  return { def[2], def[3], def[4] }
end

-- A game's colours: the shell, its edges and lights, and the page.
function Device.theme(game)
  local shell = COLORS[game] or COLORS.emerald
  return {
    shell = shell, dark = mix(shell, BLACK, 0.55), mid = mix(shell, BLACK, 0.25), light = mix(shell, WHITE, 0.45),
    top = mix(shell, WHITE, 0.12), page = PAPER, row = mix(PAPER, shell, 0.16),
    rim = mix({ 216, 200, 160 }, shell, 0.25),
  }
end

local function setColor(rgb) love.graphics.setColor(rgb[1] / 255, rgb[2] / 255, rgb[3] / 255, 1) end
Device.setColor = setColor

local function disc(rgb, x, y, r)
  setColor(rgb)
  love.graphics.circle("fill", x, y, r)
end

function Device.gradient(ui, from, to, x, y, w, h)
  for i = 0, h - 1, 3 do ui.box(mix(from, to, i / h), x, y + i, w, math.min(3, h - i)) end
end

-- Centred on `x`.
function Device.middle(ui, text, x, y, rgb, big, shade)
  ui.text(text, x - math.floor(ui.width(text, not big) / 2), y, rgb, not big, shade)
end

function Device.chip(ui, id, x, y, w)
  local rgb = Device.typeColor(id)
  ui.box(mix(rgb, BLACK, 0.35), x, y, w, 12, 3)
  ui.box(rgb, x, y, w, 11, 3)
  Device.middle(ui, (Device.TYPES[id] or Device.TYPES[9])[1], x + math.floor(w / 2), y - 1, ui.WHITE, false, CHIP_SHADE)
end

-- The mark of a new catch's entry.
function Device.fresh(ui, x, y)
  ui.box({ 136, 24, 32 }, x, y, 27, 12, 3)
  ui.box({ 224, 56, 56 }, x, y, 27, 11, 3)
  Device.middle(ui, "NEW", x + 14, y - 1, ui.WHITE, false, CHIP_SHADE)
end

-- The 8x8 mark of the caught ones.
function Device.ball(ui, icons, x, y) ui.drawing(icons.BALL, x, y) end

-- The lens and the three lamps, `x`, `y` the lens' middle.
function Device.lights(ui, theme, x, y)
  local r = math.min(9, y - 3)
  disc(ui.WHITE, x, y, r)
  disc({ 40, 120, 208 }, x, y, r - 2)
  disc({ 120, 200, 248 }, x, y, 4)
  ui.box(ui.WHITE, x - 3, y - 4, 3, 3, 1)
  for i, lamp in ipairs(LAMPS) do
    disc(theme.dark, x + r + 2 + i * 9, 8, 3)
    disc(lamp, x + r + 2 + i * 9, 8, 2)
  end
end

-- The device closed, under its list and its filters.
function Device.shell(ui, view)
  local theme = view.theme
  Device.gradient(ui, theme.top, theme.mid, 0, 0, 240, 160)
  ui.box(theme.dark, 0, 0, 9, 160)
  for y = 6, 150, 24 do
    ui.box(mix(theme.shell, WHITE, 0.1), 2, y, 5, 16, 2)
    ui.box(theme.light, 2, y, 1, 16)
  end
  ui.box(theme.dark, 238, 0, 2, 160)
  ui.box(theme.light, 9, 0, 229, 1)
  Device.lights(ui, theme, 22, 11)
end

-- A page without tabs, for the filters (Filters.lua) and the size; `word` at
-- its right.
function Device.sheet(ui, view, title, word)
  local theme = view.theme
  Device.shell(ui, view)
  ui.box(theme.dark, 12, 19, 224, 137, 4)
  ui.box(theme.page, 13, 20, 222, 135, 3)
  ui.text(title, 68, 1, ui.WHITE, false, TEXT_SHADE)
  ui.textTo(234, word, 3, ui.WHITE)
end

-- The first type that is not Normal gives the picture its colour.
local function mainColor(types) return Device.typeColor(types[1] == 0 and types[2] or types[1]) end

-- The screen with the Pokemon, whole: 64x64 at 10,29.
local function screen(ui, view)
  local rgb, G = mainColor(view.types), love.graphics
  ui.box(view.theme.dark, 4, 25, 76, 73, 4)
  ui.box({ 232, 236, 240 }, 5, 26, 74, 71, 3)
  Device.gradient(ui, mix(rgb, WHITE, 0.72), mix(rgb, WHITE, 0.15), 8, 29, 68, 65)
  local line = mix(rgb, WHITE, 0.62)
  setColor(line)
  G.circle("line", 42, 62, 30)
  G.circle("line", 42, 62, 29)
  ui.box(line, 8, 61, 68, 2)
  ui.stand(view.species, 10, 29, { shade = mix(rgb, BLACK, 0.35), away = view.away })
end

local function arrows(ui)
  for i = 0, 3 do
    ui.box(ui.WHITE, 30 - i, 147 + i, 1 + 2 * i, 1)
    ui.box(ui.WHITE, 54 - i, 150 - i, 1 + 2 * i, 1)
  end
end

local function types(ui, pair)
  if pair[2] == pair[1] then return Device.chip(ui, pair[1], 22, 128, 40) end
  Device.chip(ui, pair[1], 2, 128, 39)
  Device.chip(ui, pair[2], 42, 128, 39)
end

-- The left half.
local function hero(ui, view)
  local theme = view.theme
  Device.gradient(ui, theme.top, theme.mid, 0, 0, 84, 160)
  ui.box(theme.dark, 83, 0, 1, 160)
  Device.lights(ui, theme, 13, 12)
  for i = 0, 3 do ui.box(theme.dark, 64 + i * 4, 5, 2, 9) end
  screen(ui, view)
  Device.middle(ui, view.name, 42, 99, ui.WHITE, true, TEXT_SHADE)
  ui.text(("No%03d"):format(view.number), 24, 113, ui.WHITE, true, TEXT_SHADE)
  if view.caught then Device.ball(ui, view.icons, 58, 117) end
  types(ui, view.types)
  if view.fresh then Device.fresh(ui, 28, 144) else arrows(ui) end
end

local function tabs(ui, view)
  local x, theme = TAB_X, view.theme
  for _, name in ipairs(view.tabs) do
    local on = name == view.tab
    local w = on and TAB_ON or TAB_OFF
    ui.box(on and theme.page or theme.mid, x, 2, w, on and 20 or 15, 3)
    ui.drawing({ rows = view.marks.TABS[name], ink = { w = on and theme.mid or theme.light } }, x + (on and 5 or 7), 5)
    if on then ui.text(name, x + 18, 2, ui.INK, true) end
    x = x + w + TAB_GAP
  end
end

-- With the page over both halves, for the map.
function Device.wide(ui, view)
  local theme = view.theme
  Device.gradient(ui, theme.top, theme.mid, 0, 0, 84, 18)
  ui.box(theme.dark, 84, 0, 156, 18)
  ui.box(theme.dark, 0, 18, 240, 142)
  tabs(ui, view)
  ui.text(view.name, 6, 1, ui.WHITE, false, TEXT_SHADE)
  ui.box(theme.page, 5, 18, 230, 140, 3)
end

-- Everything but the page's own content (Pages.lua).
function Device.draw(ui, view)
  local theme = view.theme
  hero(ui, view)
  ui.box(theme.dark, 84, 0, 156, 160)
  tabs(ui, view)
  ui.box(theme.page, 86, 19, 152, 126, 3)
  if view.fresh and view.tab ~= "WHERE" then ui.text("NEW ENTRY", 90, 146, theme.light, true) end
  if view.tab == "INFO" and view.caught then ui.textTo(195, "SELECT SIZE", 146, theme.light) end
  if view.tab == "WHERE" then ui.text("SELECT MAP", 90, 146, theme.light, true) end
  ui.text("{B_BUTTON} BACK", 201, 146, ui.WHITE, true)
end

return Device
