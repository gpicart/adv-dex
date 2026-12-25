-- The pages of the new Pokedex's tabs, on the device's right half (152x126 at
-- 86,19).  Each takes the brush, the view and what it says; the ones that
-- can be longer than the page start at row `view.top`.
local Pages = {}

-- Rows on a page.
Pages.ROWS = { WHERE = 5, MOVES = 8 }

local BANNER_SHADE = { 0, 0, 0, 0.4 }
local X, W, RIGHT, Y, MIDDLE = 88, 148, 233, 22, 162

local function stripe(ui, view, i, y, h)
  if i % 2 == 1 then ui.box(view.theme.row, X, y, W, h, 2) end
end

local function nothing(ui, view, text) view.device.middle(ui, text, MIDDLE, 76, ui.INK) end

-- The rows that fit from `view.top`, and the arrow when there are more.
local function eachRow(ui, view, rows, h, fn)
  local fit = Pages.ROWS[view.tab]
  for i = 1, math.min(fit, #rows - view.top) do
    local y = Y + (i - 1) * h
    local row = rows[view.top + i]
    if row.title then
      Pages.banner(ui, view, row, X, y + 2, W, h - 5)
    elseif not row.blank then
      stripe(ui, view, i, y, h)
      fn(row, y)
    end
  end
  if #rows > fit then ui.text("{A_BUTTON} MORE", 163, 146, ui.WHITE, true) end
end

-- The region the rows under it are of, in its game's colour.
function Pages.banner(ui, view, row, x, y, w, h)
  local theme = view.device.theme(row.game)
  ui.box(theme.dark, x, y, w, h, 3)
  ui.box(row.game and theme.shell or theme.dark, x + 1, y + 1, w - 2, h - 2, 2)
  local text = y + math.floor((h - 15) / 2)
  ui.text(row.title, x + 7, text, ui.WHITE, false, BANNER_SHADE)
  if row.pages > 1 then ui.textTo(x + w - 7, ("%d/%d"):format(row.page, row.pages), text, ui.WHITE) end
end

function Pages.INFO(ui, view, info)
  local theme = view.theme
  ui.text(info.category, 91, 21, ui.INK)
  ui.box(theme.row, X, 37, W, 14, 2)
  ui.text("HT", 92, 37, theme.mid, true)
  ui.text(info.height, 106, 37, ui.INK, true)
  ui.text("WT", 152, 37, theme.mid, true)
  ui.text(info.weight, 166, 37, ui.INK, true)
  ui.text(info.abilities, 92, 51, theme.mid, true)
  ui.box(theme.rim, 90, 65, 144, 1)
  for i, line in ipairs(info.lines) do ui.text(line, 91, 55 + i * 11, ui.INK, true) end
end

-- A 12x12 drawing in the middle of a 16x16 tile.
function Pages.tile(ui, view, name, x, y)
  local def = view.marks.SOURCES[name] or view.icons.WAYS[name]
  ui.frame(def.edge, def.tile, x, y, 16, 16)
  local left, right, top, bottom = 99, 0, 99, 0
  for r, row in ipairs(def.rows) do
    local from, to = row:find("[^.].*[^.]")
    if from then
      left, right, top, bottom = math.min(left, from), math.max(right, to), math.min(top, r), r
    end
  end
  local function start(first, last) return math.floor((16 - (last - first + 1)) / 2) - first + 1 end
  ui.drawing(def, x + start(left, right), y + start(top, bottom))
end

local function wild(ui, view, row, y)
  local theme = view.theme
  ui.text(view.levels(row), 112, y + 11, theme.mid, true)
  if row.side then
    for i, hour in ipairs({ "day", "night" }) do
      local x = 163 + (i - 1) * 37
      ui.drawing(view.icons.HOURS[hour], x, y + 15)
      ui.text(view.percent(row[hour]), x + 10, y + 11, hour == row.side and ui.INK or theme.mid, true)
    end
    return
  end
  ui.box(theme.rim, 164, y + 16, 40, 5, 2)
  ui.box(theme.shell, 164, y + 16, math.max(2, math.floor(40 * math.min(100, row.share) / 100)), 5, 2)
  ui.textTo(RIGHT, view.percent(row.share), y + 11, ui.INK)
end

function Pages.WHERE(ui, view, rows)
  if #rows == 0 then return nothing(ui, view, "NOT IN THIS GAME") end
  eachRow(ui, view, rows, 24, function(row, y)
    Pages.tile(ui, view, row.icon, 91, y + 4)
    ui.text(row.name, 112, y, row.guest and ui.ORANGE or ui.INK, true)
    if row.note then
      ui.text(row.note, 112, y + 11, view.theme.mid, true)
    else
      wild(ui, view, row, y)
    end
  end)
end

local function step(ui, view, row, y, h)
  local lift, half = math.floor((h - 34) / 2) - 1, math.floor(h / 2)
  ui.icon(row.from, 86, y + lift, view.state(row.from) == "unseen")
  view.device.setColor(view.theme.shell)
  love.graphics.polygon("fill", 118, y + half - 4, 118, y + half + 4, 123, y + half)
  ui.icon(row.to, 122, y + lift, view.state(row.to) == "unseen")
  ui.text(view.nameOf(row.to), 156, y + half - 13, row.to == view.species and view.theme.mid or ui.INK, true)
  ui.text(row.how, 156, y + half - 2, view.theme.mid, true)
end

function Pages.EVO(ui, view, steps)
  if #steps == 0 then return nothing(ui, view, "IT DOES NOT EVOLVE") end
  local h = #steps > 3 and 24 or 38
  for i, row in ipairs(steps) do
    local y = Y + (i - 1) * h
    stripe(ui, view, i, y, h)
    step(ui, view, row, y, h)
  end
end

function Pages.MOVES(ui, view, moves)
  eachRow(ui, view, moves, 15, function(move, y)
    ui.textTo(104, tostring(move.level), y, view.theme.mid)
    ui.text(move.name, 109, y, ui.INK, true)
    view.device.chip(ui, move.type, 177, y + 2, 38)
    ui.textTo(234, move.power and tostring(move.power) or "-", y, ui.INK)
  end)
end

return Pages
