-- The filters' screen: which Pokedex, which Pokemon, of what type and first
-- letter, in what order, and at its foot the first ones that fit.  The d-pad
-- goes over them all and A picks (a type or a letter again lets it go);
-- SELECT clears them, and B or START goes back to the list.
local Filters = {}

local BLACK = { 16, 18, 34 }
local SHADE, PALE_SHADE = { 0, 0, 0, 0.4 }, { 0, 0, 0, 0.15 }
-- Where the filters go, and the strip of those found under them.
local X, W, TOP = 20, 210, 22
local STRIP_Y, STRIP_H, SHOWN = 128, 24, 6

-- `columns`: how many across, all of them without it.  `skip`: the values
-- before the first on the screen, for one that has no word for "none".
local ROWS = {
  { key = "dex", title = "POKéDEX", height = 13, skip = 0 },
  { key = "show", title = "SHOW", height = 13, skip = 0 },
  { key = "type", title = "TYPE", height = 14, skip = 1, columns = 6 },
  { key = "letter", title = "FIRST LETTER", height = 14, skip = 1, space = 1 },
  { key = "order", title = "ORDER", height = 13, skip = 0 },
}

-- The rows of `roster`, one under the other with the same gap.
function Filters.layout(roster)
  local rows, tall = {}, 0
  for _, def in ipairs(ROWS) do
    local count = #roster.values[def.key] - def.skip
    if def.key ~= "dex" or count > 1 then
      local columns = def.columns or count
      local row = { key = def.key, title = def.title, skip = def.skip, height = def.height, space = def.space or 3,
        count = count, columns = columns, lines = math.ceil(count / columns) }
      rows[#rows + 1], tall = row, tall + row.lines * row.height
    end
  end
  local room = STRIP_Y - TOP - 1 - tall
  local gap = math.min(6, math.floor(room / #rows))
  local y = TOP + math.floor((room - gap * (#rows - 1)) / 2)
  for _, row in ipairs(rows) do
    row.y, y = y, y + row.lines * row.height + gap
  end
  return rows
end

-- The screen over `roster`: `at` the row in hand and `place` in it, first on
-- what SHOW has.
function Filters.new(roster)
  local rows = Filters.layout(roster)
  return { roster = roster, rows = rows, at = rows[1].key == "dex" and 2 or 1, place = roster.pick.show }
end

-- To row `at`, by its last line when it is reached from below, as far across
-- as it was.
local function enter(self, at, fromBelow)
  local from, to = self.rows[self.at], self.rows[at]
  local across = ((self.place - 1) % from.columns + 0.5) / from.columns
  local before = fromBelow and (to.lines - 1) * to.columns or 0
  self.at, self.place = at, math.min(to.count, before + math.floor(across * to.columns) + 1)
end

function Filters.move(self, across, down)
  local row = self.rows[self.at]
  if across ~= 0 then
    self.place = (self.place - 1 + across) % row.count + 1
    return
  end
  local line = math.floor((self.place - 1) / row.columns) + down
  if line >= 0 and line < row.lines then
    self.place = math.min(row.count, self.place + down * row.columns)
  else
    enter(self, (self.at - 1 + down) % #self.rows + 1, down < 0)
  end
end

function Filters.pick(self)
  local row, roster = self.rows[self.at], self.roster
  local value = self.place + row.skip
  if row.skip > 0 and roster.pick[row.key] == value then value = 1 end
  roster:set(row.key, value)
end

-- What there is to draw of place `i` of a row; `some`, that it would find
-- one, and `other`, that another of its row is picked.
local function cellOf(roster, row, i)
  local step, column = W / row.columns, (i - 1) % row.columns
  local x, value, some = X + math.floor(column * step), i + row.skip, roster.some[row.key]
  return {
    x = x, y = row.y + math.floor((i - 1) / row.columns) * row.height,
    w = X + math.floor((column + 1) * step) - row.space - x, h = row.height - 2,
    text = roster.values[row.key][value], type = row.key == "type" and roster.env.typeNames[i][1],
    on = roster.pick[row.key] == value, other = roster.pick[row.key] > 1, some = not some or some[value],
  }
end

local function drawWord(ui, view, cell)
  local theme, on = view.theme, cell.on
  ui.box(on and theme.dark or theme.rim, cell.x, cell.y, cell.w, cell.h, 3)
  ui.box(on and theme.shell or theme.row, cell.x, cell.y, cell.w, cell.h - 1, 3)
  local ink = on and ui.WHITE or cell.some and (theme.ink or ui.INK) or theme.faint or theme.rim
  view.device.middle(ui, cell.text, cell.x + math.floor(cell.w / 2), cell.y - 2, ink, false, on and SHADE)
end

local function drawType(ui, view, cell)
  local mix, page, rgb = view.device.mix, view.theme.page, view.device.typeColor(cell.type)
  local pale = not cell.on and (cell.other or not cell.some)
  local share = pale and 0.62 or 0
  ui.box(mix(mix(rgb, BLACK, 0.35), page, share), cell.x, cell.y, cell.w, cell.h, 3)
  ui.box(mix(rgb, page, share), cell.x, cell.y, cell.w, cell.h - 1, 3)
  view.device.middle(ui, cell.text, cell.x + math.floor(cell.w / 2), cell.y - 1,
    pale and mix(ui.WHITE, page, 0.25) or ui.WHITE, false, pale and PALE_SHADE or SHADE)
end

local function drawCell(ui, view, cell)
  local draw = cell.type and drawType or drawWord
  draw(ui, view, cell)
end

-- The one in hand goes last, because its ring is over the ones beside it.
local function drawRows(ui, view, self)
  for at, row in ipairs(self.rows) do
    for i = 1, row.count do
      if at ~= self.at or i ~= self.place then drawCell(ui, view, cellOf(self.roster, row, i)) end
    end
  end
  local cell = cellOf(self.roster, self.rows[self.at], self.place)
  ui.box(view.theme.ring or view.theme.dark, cell.x - 2, cell.y - 2, cell.w + 4, cell.h + 4, 4)
  ui.box(ui.WHITE, cell.x - 1, cell.y - 1, cell.w + 2, cell.h + 2, 3)
  drawCell(ui, view, cell)
end

-- How many fit, and the first of them.
local function drawFound(ui, view, list)
  local theme, middle = view.theme, view.device.middle
  ui.box(theme.rim, X - 4, STRIP_Y, W + 5, STRIP_H, 3)
  ui.box(theme.glass or theme.row, X - 3, STRIP_Y + 1, W + 3, STRIP_H - 2, 2)
  middle(ui, tostring(#list), X + 13, STRIP_Y - 1, theme.ink or ui.INK, true)
  middle(ui, "FOUND", X + 13, STRIP_Y + 11, theme.soft or theme.mid)
  for i = 1, math.min(SHOWN, #list) do
    ui.icon(list[i], X + 1 + i * 28, STRIP_Y - 7, view.state(list[i]) == "unseen")
  end
  if #list <= SHOWN then return end
  for i = 0, 2 do ui.box(theme.mid, X + W - 8 + i * 3, STRIP_Y + 11, 2, 2) end
end

-- `sheet`: the model's own page (Skins.lua), in the colours of the type picked.
function Filters.draw(ui, view, self, sheet)
  local type = self.roster.env.typeNames[self.roster.pick.type - 1]
  sheet(ui, view, self.rows[self.at].title, "SELECT CLEAR", type and { type[1], type[1] })
  drawRows(ui, view, self)
  drawFound(ui, view, self.roster.list)
end

return Filters
