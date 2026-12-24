-- The field notebook's five pages, on the paper (190x129 at 20,23).  Each
-- takes the brush, the view and what it says, like the device's (Pages.lua).
local Pages = {}

Pages.ROWS = { WHERE = 7, MOVES = 7 }

local LEFT, RIGHT, TOP, MIDDLE = 22, 206, 25, 114
local STEP = 18
local BARS = {
  { "HP", "hp", { 72, 168, 88 } }, { "ATTACK", "atk", { 216, 72, 56 } }, { "DEFENSE", "def", { 232, 144, 40 } },
  { "SP. ATK", "spa", { 72, 112, 216 } }, { "SP. DEF", "spd", { 144, 88, 192 } },
  { "SPEED", "spe", { 32, 152, 168 } },
}
-- The notebook's inks (Notebook.lua).
local PEN, PENCIL, RED = { 48, 40, 72 }, { 132, 104, 80 }, { 200, 56, 48 }
local PAPER, RULE, DARK = { 246, 232, 198 }, { 222, 200, 156 }, { 40, 24, 16 }

local function nothing(ui, view, text) view.device.middle(ui, text, MIDDLE, 76, PEN) end

-- The rows that fit from `view.top`, ruled, and the arrow when there are
-- more.
local function eachRow(ui, view, rows, fn)
  local fit = Pages.ROWS[view.tab]
  for i = 1, math.min(fit, #rows - view.top) do
    local y = TOP + (i - 1) * STEP
    fn(rows[view.top + i], y)
    ui.box(RULE, LEFT, y + 15, 186, 1)
  end
  if #rows > fit then ui.arrow(MIDDLE - 3, 148, 1) end
end

function Pages.INFO(ui, view, info)
  view.notebook.photo(ui, view, view.species, 23, 25, 64, 4)
  ui.text(info.category, 103, 24, PEN, true)
  local pair = view.types
  view.device.chip(ui, pair[1], 103, 38, 42)
  if pair[2] ~= pair[1] then view.device.chip(ui, pair[2], 149, 38, 42) end
  ui.text("HEIGHT", 103, 52, PENCIL, true)
  ui.textTo(204, info.height, 52, PEN)
  ui.text("WEIGHT", 103, 63, PENCIL, true)
  ui.textTo(204, info.weight, 63, PEN)
  local first, second = info.abilities:match("^(.-) / (.+)$")
  ui.text(first or info.abilities, 103, 75, RED, true)
  if second then ui.text(second, 103, 86, RED, true) end
  for i, line in ipairs(info.lines) do
    local y = 97 + (i - 1) * 11
    ui.box(view.device.mix(PAPER, RULE, 0.55), 20, y + 11, 188, 1)
    ui.text(line, LEFT, y, PEN, true)
  end
end

-- How often it is met, as a highlighter over the place's name.
local function wild(ui, view, row, y)
  local mix, green = view.device.mix, { 72, 160, 88 }
  ui.box(mix(PAPER, green, 0.12), 42, y + 2, 166, 11)
  ui.box(mix({ 255, 232, 96 }, green, 0.28), 42, y + 2, math.max(2, math.floor(1.66 * math.min(100, row.share))), 11)
  ui.textTo(178, view.levels(row), y, PENCIL)
  ui.textTo(RIGHT, view.percent(row.share), y, PEN)
end

function Pages.WHERE(ui, view, rows)
  if #rows == 0 then return nothing(ui, view, "NOT IN THIS GAME") end
  eachRow(ui, view, rows, function(row, y)
    if not row.note then wild(ui, view, row, y) end
    view.tile(ui, view, row.icon, LEFT, y - 1)
    ui.text(row.name, 45, y, row.guest and RED or PEN, true)
    if row.note then ui.textTo(RIGHT, row.note, y, PENCIL) end
  end)
end

-- A bar coloured in with a pencil.
local function bar(ui, view, rgb, y, value)
  local G, mix = love.graphics, view.device.mix
  local w = math.max(3, math.floor(112 * math.min(1, value / 160)))
  ui.box(mix(PAPER, rgb, 0.18), 94, y, 112, 8)
  ui.box(mix(PAPER, rgb, 0.65), 94, y, w, 8)
  view.device.setColor(rgb)
  for x = 0, w - 1 do
    for row = 0, 7 do
      if (x + row) % 4 == 0 then G.rectangle("fill", 94 + x, y + row, 1, 1) end
    end
  end
  G.rectangle("fill", 94 + w - 1, y, 1, 8)
end

function Pages.STATS(ui, view, facts)
  for i, def in ipairs(BARS) do
    local y, value = 24 + (i - 1) * 14, facts.stats[def[2]]
    ui.text(def[1], 23, y, view.device.mix(def[3], DARK, 0.25), true)
    ui.textTo(88, tostring(value), y, PEN)
    bar(ui, view, def[3], y + 3, value)
  end
  ui.text("TOTAL", 23, 108, PENCIL, true)
  ui.textTo(88, tostring(facts.total), 108, RED)
  ui.box(RED, 72, 120, 18, 1)
  ui.box(RULE, LEFT, 124, 186, 1)
  ui.text(facts.gender, 23, 125, PEN, true)
  ui.textTo(RIGHT, "CATCH " .. facts.catch, 125, PEN)
  ui.text("EGG GROUP", 23, 137, PENCIL, true)
  ui.textTo(RIGHT, facts.eggs, 137, PEN)
end

local function arrow(ui, x, y)
  ui.box(RED, x - 6, y, 7, 2)
  love.graphics.polygon("fill", x, y - 4, x, y + 5, x + 5, y)
end

-- One after the other, in photos: { species, how } each.
local function album(ui, view, line)
  local x = math.floor(115 - #line * 63 / 2)
  for i, one in ipairs(line) do
    local y, me = 34 + (i % 2) * 8, one.species == view.species
    view.notebook.photo(ui, view, one.species, x, y, 58, 2)
    view.device.middle(ui, view.nameOf(one.species), x + 31, y + 69, me and RED or PEN)
    if me then ui.box(RED, x + 10, y + 82, 42, 1) end
    if one.how then view.device.middle(ui, one.how, x + 31, y + 82, PENCIL) end
    if i > 1 then arrow(ui, x, 28) end
    x = x + 63
  end
end

local function target(ui, view, step, x, y)
  local orange = { 232, 152, 48 }
  ui.box(view.device.mix(PAPER, orange, 0.16), x, y, 208 - x, 23, 2)
  ui.icon(step.to, x - 3, y - 7, view.state(step.to) == "unseen")
  ui.text(view.nameOf(step.to), x + 29, y - 1, step.to == view.species and RED or PEN, true)
  ui.text(step.how, x + 29, y + 10, view.device.mix(orange, DARK, 0.35), true)
end

-- Several from the same one.
local function fan(ui, view, steps)
  local root = steps[1].from
  view.notebook.photo(ui, view, root, LEFT, 42, 64, 4)
  view.device.middle(ui, view.nameOf(root), 58, 116, root == view.species and RED or PEN)
  for i, step in ipairs(steps) do
    local y = 24 + (i - 1) * 25
    arrow(ui, 102, y + 11)
    target(ui, view, step, 109, y)
  end
end

local function each(ui, view, steps)
  for i, step in ipairs(steps) do
    local y = 24 + (i - 1) * 25
    ui.icon(step.from, 26, y - 7, view.state(step.from) == "unseen")
    arrow(ui, 70, y + 11)
    target(ui, view, step, 82, y)
  end
end

-- "line" when each comes from the one before, "fan" when all come from the
-- same one, "tree" for the rest.
function Pages.shape(steps)
  local line, same = #steps <= 2, true
  for i = 2, #steps do
    line = line and steps[i].from == steps[i - 1].to
    same = same and steps[i].from == steps[1].from
  end
  return line and "line" or same and "fan" or "tree"
end

function Pages.EVO(ui, view, steps)
  if #steps == 0 then return nothing(ui, view, "IT DOES NOT EVOLVE") end
  local shape = Pages.shape(steps)
  if shape == "fan" then return fan(ui, view, steps) end
  if shape == "tree" then return each(ui, view, steps) end
  local line = { { species = steps[1].from } }
  for i, step in ipairs(steps) do line[i + 1] = { species = step.to, how = step.how } end
  album(ui, view, line)
end

function Pages.MOVES(ui, view, moves)
  eachRow(ui, view, moves, function(move, y)
    ui.textTo(36, tostring(move.level), y, RED)
    ui.text(move.name, 42, y, PEN, true)
    view.device.chip(ui, move.type, 136, y + 1, 42)
    ui.textTo(RIGHT, move.power and tostring(move.power) or "-", y, PEN)
  end)
end

return Pages
