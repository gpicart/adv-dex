-- The device closed: its cover is the list, 8x4 miniatures, with the name of
-- the one under the cursor on the plate at the foot.
local Cover = {}

local WHITE, BLACK = { 255, 255, 255 }, { 16, 18, 34 }
local SHADE = { 0, 0, 0, 0.4 }
local X, Y, CELL = 17, 23, 26
local UNSEEN = { 72, 78, 104 }

local function shell(ui, view)
  local theme, mix, device = view.theme, view.device.mix, view.device
  device.gradient(ui, theme.top, theme.mid, 0, 0, 240, 160)
  ui.box(theme.dark, 0, 0, 9, 160)
  for y = 6, 150, 24 do
    ui.box(mix(theme.shell, WHITE, 0.1), 2, y, 5, 16, 2)
    ui.box(theme.light, 2, y, 1, 16)
  end
  ui.box(theme.dark, 238, 0, 2, 160)
  ui.box(theme.light, 9, 0, 229, 1)
  device.lights(ui, theme, 22, 11)
end

-- Where the dexes' names go, each { name, x, w }, and the ball of the caught
-- ones after them.  Four take the room between the lamps and the edge.
function Cover.tabs(names, width)
  local tight = #names > 3
  local x, room, gap = #names > 2 and 66 or 82, 14, 3
  if tight then x, room, gap = 64, 8, 2 end
  local out = {}
  for i, name in ipairs(names) do
    local w = width(name) + room
    out[i] = { name = name, x = x, w = w }
    x = x + w + gap
  end
  return out, tight and 206 or 197
end

-- The dexes' names, the one on show lit, and how many of it are caught.
local function head(ui, view)
  local roster = view.roster
  local tabs, ball = Cover.tabs(roster.values.dex, function(name) return ui.width(name, true) end)
  for i, tab in ipairs(tabs) do
    local on = i == roster.pick.dex
    ui.box(on and view.theme.page or view.theme.dark, tab.x, 3, tab.w, 14, 3)
    view.device.middle(ui, tab.name, tab.x + math.floor(tab.w / 2), 3, on and ui.INK or view.theme.light)
  end
  view.device.ball(ui, view.icons, ball, 6)
  ui.text(tostring(roster.caught), ball + 10, 3, ui.WHITE, true, SHADE)
end

local function glass(ui, view)
  local mix, theme = view.device.mix, view.theme
  local lit = mix(theme.shell, WHITE, 0.82)
  ui.box(theme.dark, 12, 19, 224, 112, 4)
  ui.box({ 232, 236, 240 }, 13, 20, 222, 110, 3)
  ui.box(lit, 16, 23, 216, 104, 2)
  for y = 23, 126, 2 do ui.box(mix(lit, theme.shell, 0.07), 16, y, 216, 1) end
  local dim = mix(lit, theme.shell, 0.16)
  for i = 0, 31 do
    local col, line = i % 8, math.floor(i / 8)
    if (col + line) % 2 == 0 then ui.box(dim, X + col * CELL, Y + line * CELL, CELL, CELL, 2) end
  end
end

-- fn(species, x, y, isAtCursor) for each miniature on the glass.
local function eachCell(view, fn)
  local roster = view.roster
  for i = 1, 32 do
    local at = roster.top * roster.columns + i
    local species = roster.list[at]
    if species then
      fn(species, X + (i - 1) % 8 * CELL, Y + math.floor((i - 1) / 8) * CELL, at == roster.at)
    end
  end
end

local function mainColor(view, species)
  if view.state(species) == "unseen" then return UNSEEN end
  local pair = view.typesOf(species)
  return view.device.typeColor(pair[1] == 0 and pair[2] or pair[1])
end

local function miniatures(ui, view)
  eachCell(view, function(species, x, y, on)
    if on then
      ui.box(view.theme.dark, x - 1, y - 1, 28, 28, 3)
      ui.box(ui.WHITE, x, y, 26, 26, 2)
      ui.box(view.device.mix(mainColor(view, species), WHITE, 0.25), x + 1, y + 1, 24, 24, 2)
    end
  end)
  -- After every cell, because a miniature is wider than its own.
  eachCell(view, function(species, x, y)
    local state = view.state(species)
    ui.icon(species, x - 3, y - 6, state == "unseen")
    if state == "caught" then view.device.ball(ui, view.icons, x + 18, y + 18) end
  end)
end

local function scrollbar(ui, view)
  local lines = view.roster:lines()
  if lines <= 4 then return end
  local h = math.max(8, math.floor(100 * 4 / lines))
  ui.box(view.theme.rim, 227, 25, 3, 100, 1)
  ui.box(view.theme.shell, 227, 25 + math.floor((100 - h) * view.roster.top / (lines - 4) + 0.5), 3, h, 1)
end

local function plate(ui, view)
  local theme, roster = view.theme, view.roster
  local species = roster:species()
  ui.box(theme.dark, 12, 133, 147, 25, 3)
  ui.box(view.device.mix(theme.dark, BLACK, 0.45), 14, 135, 143, 21, 2)
  if not species then return ui.text("NOTHING FITS THE FILTER", 18, 138, theme.light, true) end
  ui.text(("%03d"):format(roster:number(species)), 18, 138, theme.light, true)
  ui.text(view.nameOf(species), 40, 136, ui.WHITE)
  if view.state(species) == "unseen" then return end
  local pair = view.typesOf(species)
  if pair[1] == pair[2] then return view.device.chip(ui, pair[1], 110, 140, 44) end
  view.device.chip(ui, pair[1], 110, 135, 44)
  view.device.chip(ui, pair[2], 110, 145, 44)
end

function Cover.draw(ui, view)
  shell(ui, view)
  head(ui, view)
  glass(ui, view)
  miniatures(ui, view)
  scrollbar(ui, view)
  plate(ui, view)
  ui.text("SELECT ORIGINAL", 163, 133, view.theme.light, true, SHADE)
  ui.text("START FILTER", 163, 145, view.roster:filtered() and { 248, 216, 88 } or ui.WHITE, true, SHADE)
end

-- Something to tell over the list, until A.
function Cover.drawNews(ui, view, text)
  local theme = view.theme
  ui.box(theme.dark, 26, 58, 188, 42, 4)
  ui.box(theme.page, 28, 60, 184, 38, 3)
  view.device.middle(ui, text, 120, 64, theme.ink or ui.INK)
  view.device.middle(ui, "{A_BUTTON} OK", 120, 80, theme.mid)
end

local PANEL_X, PANEL_Y, PANEL_W, ROW_H = 48, 32, 144, 17

-- The filters over the cover, row `row` in hand.
function Cover.drawFilters(ui, view, row)
  local theme, roster, rows = view.theme, view.roster, view.filters
  local ink, soft = theme.ink or ui.INK, theme.soft or ui.GREY
  love.graphics.setColor(0, 0, 0, 0.45)
  love.graphics.rectangle("fill", 0, 0, 240, 160)
  ui.box(theme.dark, PANEL_X - 2, PANEL_Y - 2, PANEL_W + 4, 40 + #rows * ROW_H, 4)
  ui.box(theme.page, PANEL_X, PANEL_Y, PANEL_W, 36 + #rows * ROW_H, 3)
  ui.box(theme.shell, PANEL_X, PANEL_Y, PANEL_W, 15, 3)
  view.device.middle(ui, "FILTER", 120, PANEL_Y, ui.WHITE, false, SHADE)
  for i, filter in ipairs(rows) do
    local y, on = PANEL_Y + 1 + i * ROW_H, i == row
    if on then ui.box(theme.row, PANEL_X + 3, y, PANEL_W - 6, ROW_H - 1, 2) end
    ui.text(filter.label, PANEL_X + 8, y + 1, on and ink or soft, true)
    view.device.middle(ui, roster:label(filter.key), 152, y + 1, on and theme.mid or ink)
    if on then
      for a = 0, 3 do
        ui.box(theme.mid, 116 - a, y + 5 + a, 1, 7 - 2 * a)
        ui.box(theme.mid, 184 + a, y + 5 + a, 1, 7 - 2 * a)
      end
    end
  end
  local y = PANEL_Y + 3 + (#rows + 1) * ROW_H
  ui.text(#roster.list .. " FOUND", PANEL_X + 8, y, ink, true)
  ui.textTo(PANEL_X + PANEL_W - 8, "SELECT CLEAR", y, soft)
end

return Cover
