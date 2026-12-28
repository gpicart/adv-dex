-- The DexNav's area screen: a line of icons for each way of meeting a
-- Pokemon on the map, and the one under the cursor at the foot.
local AreaView = {}

local PITCH, LINE_H, LEFT, TOP, FOOT = 26, 28, 25, 20, 132
local LONG = 85 -- a map's name that reaches SELECT's mark

local OFF = { 72, 78, 104 }
local SKY = { morning = { 255, 208, 184 }, day = { 255, 236, 176 }, night = { 120, 144, 232 } }

-- START's mark, lit while SELECT on the map opens the DexNav.
local function startMark(ui, view)
  local lit = view.onSelect()
  ui.box(lit and ui.GREEN or OFF, 157, 4, 32, 12, 2)
  ui.text("START", 173 - math.floor(ui.width("START", true) / 2), 3, lit and ui.WHITE or ui.EDGE, true)
end

-- SELECT's: the parts of the day, the one shown lit and the game's own
-- underlined.  Three of them, or two by a long name, are narrower.
local function hourMark(ui, view)
  if not view.byHour then return end
  local w = (#view.parts > 2 or ui.width(view.title) > LONG) and 11 or 13
  local left = 154 - w * #view.parts
  ui.textTo(left - 3, "SELECT", 3, ui.EDGE)
  for i, hour in ipairs(view.parts) do
    local x = left + (i - 1) * w
    ui.box(hour == view.hour and SKY[hour] or OFF, x, 3, w, 12)
    ui.drawing(view.icons.HOURS[hour], x + (w - 7) / 2, 6)
    if hour == view.now then ui.box(ui.WHITE, x + 2, 16, w - 4, 1) end
  end
end

local function head(ui, view)
  ui.box(ui.DARK, 0, 0, 240, 19)
  ui.text(view.title, 6, 2, ui.WHITE)
  hourMark(ui, view)
  startMark(ui, view)
  ui.textTo(226, view.own .. "/" .. view.all, 4, ui.WHITE)
  ui.drawing(view.icons.BALL, 228, 6)
end

local function tile(ui, def, x, y)
  ui.frame(def.edge, def.tile, x, y, 18, 18)
  ui.drawing(def, x + 3, y + 3)
end

-- The sun or the moon of a Pokemon, only while its own hour is on view: a
-- moon among those of the day looks like a mistake.  The card says it always.
function AreaView.mark(view, row)
  if row.side == view.hour then return view.icons.HOURS[row.side] end
  local isOfBoth = row.side == "day" and view.hour == "morning" and 2 * (row.morning or 0) > row.day
  return isOfBoth and view.icons.HOURS.day or nil
end

local function cell(ui, view, row, x, y, chosen)
  if chosen then ui.frame({ 248, 168, 32 }, { 255, 240, 200 }, x, y + 1, PITCH, LINE_H - 3) end
  if row.guest then ui.corner(x + PITCH - 2, y + 2) end
  local state = view.state(row.species)
  ui.icon(row.species, x - 3, y - 5, state == "unseen")
  local mark = AreaView.mark(view, row)
  if mark then ui.drawing(mark, x + 2, y + 17) end
  if state == "caught" then ui.drawing(view.icons.BALL, x + 17, y + 17) end
end

local function lineAt(ui, view, n, y)
  local cursor = view.cursor
  local line, after = cursor.lines[n], cursor.lines[n + 1]
  if line.first then tile(ui, view.icons.WAYS[line.way.key], 4, y + 5) end
  for i, row in ipairs(line.cells) do
    cell(ui, view, row, LEFT + (i - 1) * PITCH, y, n == cursor.line and i == cursor.col)
  end
  if not after or after.first then ui.box(ui.LINE, 4, y + LINE_H - 1, 228, 1) end
end

local function foot(ui, view)
  ui.box(ui.PANEL, 0, FOOT, 240, 28)
  ui.box(ui.EDGE, 0, FOOT, 240, 1)
  if view.notice then return ui.text(view.notice, 6, FOOT + 6, ui.INK) end
  local way, row = view.cursor:at()
  if not row then return end
  ui.text(view.name(row.species), 6, FOOT, ui.INK)
  ui.textTo(234, view.levels(row), FOOT + 2, ui.INK)
  local mark = AreaView.mark(view, row)
  if mark then ui.drawing(mark, 97, FOOT + 18) end
  ui.text(way.label .. (row.guest and "  GUEST" or ""), 6, FOOT + 14, row.guest and ui.ORANGE or ui.GREY, true)
  ui.share(110, FOOT + 19, 70, row.share)
  ui.text(view.percent(row.share), 184, FOOT + 14, ui.INK, true)
  ui.text("{A_BUTTON}", 222, FOOT + 14, ui.INK, true)
end

-- `ui` is Paint's brush; `view` is what DexNav.lua's screen says of itself.
function AreaView.draw(ui, view)
  ui.box(ui.WHITE, 0, 0, 240, 160)
  head(ui, view)
  local cursor = view.cursor
  if #cursor.lines == 0 then ui.text("No wild POKéMON here.", 58, 66, ui.GREY) end
  for k = 1, math.min(cursor.ON_SCREEN, #cursor.lines - cursor.top) do
    lineAt(ui, view, cursor.top + k, TOP + (k - 1) * LINE_H)
  end
  local above, below = cursor:more()
  if above then ui.arrow(232, 25, -1) end
  if below then ui.arrow(232, 126, 1) end
  foot(ui, view)
end

return AreaView
