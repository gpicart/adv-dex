-- The dark model's five pages, between the name and the tabs (y 20 to 145).
-- Each takes the brush, the view and what it says, like the device's
-- (Pages.lua).
local Pages = {}

Pages.ROWS = { WHERE = 7, MOVES = 7 }

local LEFT, RIGHT, TOP, STEP = 8, 233, 23, 17
local BARS = {
  { "HP", "hp", { 96, 208, 112 } }, { "ATTACK", "atk", { 248, 96, 80 } }, { "DEFENSE", "def", { 248, 176, 64 } },
  { "SP. ATK", "spa", { 112, 152, 255 } }, { "SP. DEF", "spd", { 184, 128, 240 } },
  { "SPEED", "spe", { 64, 208, 224 } },
}

local function nothing(ui, view, text) view.device.middle(ui, text, 120, 76, ui.WHITE) end

-- The rows that fit from `view.top`, and the arrow when there are more.
local function eachRow(ui, view, rows, fn)
  local fit = Pages.ROWS[view.tab]
  for i = 1, math.min(fit, #rows - view.top) do
    local y = TOP + (i - 1) * STEP
    local row = rows[view.top + i]
    if row.title then
      view.banner(ui, view, row, 4, y, 232, 15)
    elseif not row.blank then
      view.look.pane(4, y, 232, 15)
      fn(row, y)
    end
  end
  if #rows <= fit then return end
  for i = 0, 3 do ui.box(ui.WHITE, 117 + i, 141 + i, 7 - 2 * i, 1) end
end

-- The game's text over the Pokemon's feet, on A.
local function entryText(ui, view, lines)
  local h = #lines * 11 + 4
  local y = 143 - h
  view.look.pane(4, y, 232, h, nil, 0.8)
  ui.box(view.accent.main, 4, y, 2, h)
  for i, line in ipairs(lines) do ui.text(line, 10, y + (i - 1) * 11 + 1, ui.WHITE, true) end
end

function Pages.INFO(ui, view, info)
  local light, pair, shade = view.accent.light, view.types, view.look.SHADE
  view.device.chip(ui, pair[1], LEFT, 24, 42)
  if pair[2] ~= pair[1] then view.device.chip(ui, pair[2], 53, 24, 42) end
  ui.text(info.category, LEFT, 37, ui.WHITE, true, shade)
  ui.text("HT", LEFT, 50, light, true)
  ui.text(info.height, 22, 50, ui.WHITE, true)
  ui.text("WT", LEFT, 61, light, true)
  ui.text(info.weight, 22, 61, ui.WHITE, true)
  local first, second = info.abilities:match("^(.-) / (.+)$")
  ui.text(first or info.abilities, LEFT, 75, ui.WHITE, true, shade)
  if second then ui.text(second, LEFT, 86, ui.WHITE, true, shade) end
  if view.reading then return entryText(ui, view, info.lines) end
  ui.text("{A_BUTTON} ENTRY", LEFT, 130, view.look.SOFT, true)
  if view.caught then ui.text("SELECT SIZE", LEFT, 119, view.look.SOFT, true) end
end

local function wild(ui, view, row, y)
  local best = view.best(row)
  ui.textTo(165, view.levels(row), y, view.look.SOFT)
  view.look.pane(170, y + 6, 34, 4, ui.WHITE, 0.16)
  ui.box(view.accent.light, 170, y + 6, math.max(1, math.floor(0.34 * math.min(100, best))), 4)
  if row.side then ui.drawing(view.icons.HOURS[row.side], RIGHT - 10 - ui.width(view.percent(best), true), y + 4) end
  ui.textTo(RIGHT, view.percent(best), y, ui.WHITE)
end

function Pages.WHERE(ui, view, rows)
  if #rows == 0 then return nothing(ui, view, "NOT IN THIS GAME") end
  eachRow(ui, view, rows, function(row, y)
    view.tile(ui, view, row.icon, 5, y - 1)
    ui.text(row.name, 26, y, row.guest and view.look.GUEST or ui.WHITE, true)
    if row.note then ui.textTo(RIGHT, row.note, y, view.look.SOFT) else wild(ui, view, row, y) end
  end)
end

function Pages.STATS(ui, view, facts)
  local look = view.look
  look.pane(4, 24, 150, 92, nil, 0.55)
  for i, def in ipairs(BARS) do
    local y, value = 24 + (i - 1) * 13, facts.stats[def[2]]
    ui.text(def[1], 9, y, def[3], true)
    ui.textTo(70, tostring(value), y, ui.WHITE)
    look.pane(75, y + 5, 74, 5, ui.WHITE, 0.14)
    ui.box(def[3], 75, y + 5, math.max(2, math.floor(74 * math.min(1, value / 160))), 5)
  end
  ui.text("TOTAL", 9, 102, look.SOFT, true)
  ui.textTo(70, tostring(facts.total), 102, ui.WHITE)
  look.pane(4, 119, 232, 24, nil, 0.8)
  ui.box(view.accent.main, 4, 119, 2, 24)
  ui.text(facts.gender, 10, 119, ui.WHITE, true)
  ui.textTo(231, "CATCH " .. facts.catch, 119, ui.WHITE)
  ui.text("EGG GROUP", 10, 130, look.SOFT, true)
  ui.textTo(231, facts.eggs, 130, ui.WHITE)
end

local function arrow(view, x, y)
  view.device.setColor(view.accent.light)
  love.graphics.polygon("fill", x, y - 5, x, y + 5, x + 6, y)
end

-- One in a box of 68x70, its name and how it gets there under it.
local function portrait(ui, view, one, x, y)
  local me = one.species == view.species
  view.look.pane(x, y, 68, 70, me and view.accent.main, me and 0.75 or 0.5)
  ui.picture(one.species, x + 2, y + 3, view.state(one.species) == "unseen")
  view.device.middle(ui, view.nameOf(one.species), x + 34, y + 72, me and ui.WHITE or view.look.SOFT,
    false, view.look.SHADE)
  if one.how then view.device.middle(ui, one.how, x + 34, y + 84, view.accent.light, false, view.look.SHADE) end
end

local function album(ui, view, line)
  local x = math.floor((250 - #line * 78) / 2)
  for i, one in ipairs(line) do
    if i > 1 then arrow(view, x - 8, 66) end
    portrait(ui, view, one, x, 30)
    x = x + 78
  end
end

local function target(ui, view, step, x, y)
  view.look.pane(x, y, 236 - x, 23, nil, 0.6)
  ui.icon(step.to, x, y - 7, view.state(step.to) == "unseen")
  local me = step.to == view.species
  ui.text(view.nameOf(step.to), x + 34, y - 1, me and view.accent.light or ui.WHITE, true)
  ui.text(step.how, x + 34, y + 10, me and ui.WHITE or view.accent.light, true)
end

-- Several from the same one.
local function fan(ui, view, steps)
  portrait(ui, view, { species = steps[1].from }, 6, 40)
  for i, step in ipairs(steps) do
    local y = 22 + (i - 1) * 24
    arrow(view, 80, y + 11)
    target(ui, view, step, 90, y)
  end
end

local function each(ui, view, steps)
  for i, step in ipairs(steps) do
    local y = 22 + (i - 1) * 24
    view.look.pane(4, y, 40, 23, nil, 0.6)
    ui.icon(step.from, 8, y - 7, view.state(step.from) == "unseen")
    arrow(view, 50, y + 11)
    target(ui, view, step, 62, y)
  end
end

local EVO = { line = album, fan = fan, tree = each }

function Pages.EVO(ui, view, steps)
  if #steps == 0 then return nothing(ui, view, "IT DOES NOT EVOLVE") end
  local shape, line = view.shape(steps)
  EVO[shape](ui, view, line or steps)
end

function Pages.MOVES(ui, view, moves)
  eachRow(ui, view, moves, function(move, y)
    ui.text("LV", 9, y, view.look.SOFT, true)
    ui.textTo(36, tostring(move.level), y, ui.WHITE)
    ui.text(move.name, 44, y, ui.WHITE, true)
    view.device.chip(ui, move.type, 122, y + 2, 42)
    if move.power then ui.text("POW " .. move.power, 170, y, ui.WHITE, true) end
    ui.textTo(RIGHT, move.accuracy and move.accuracy .. "%" or "-", y, view.look.SOFT)
  end)
end

return Pages
