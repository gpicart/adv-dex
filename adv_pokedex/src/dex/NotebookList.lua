-- The field notebook's list: a page of 5x3 small photos, and a tab for each
-- Pokedex.
local List = {}

local X, Y, ACROSS, DOWN = 22, 25, 37, 39
local TABS = { { 216, 72, 64 }, { 72, 160, 88 }, { 72, 112, 200 }, { 152, 88, 184 } }
local SHORT = { NATIONAL = "NAT.", ["NAT'L"] = "NAT." }

-- With a dex for each region, its initial.
local function tabName(name, several)
  return SHORT[name] or several and name:sub(1, 1) or "REG."
end

local function tabs(ui, view)
  local roster = view.roster
  local several = #roster.values.dex > 1 and roster.values.dex[2] ~= "NATIONAL"
  for i, name in ipairs(roster.values.dex) do
    local on, y = i == roster.pick.dex, 8 + (i - 1) * 36
    view.look.mark(ui, view, TABS[(i - 1) % #TABS + 1], y, on and 33 or 28, 32)
    view.device.middle(ui, tabName(name, several), on and 226 or 224, y + 9, ui.WHITE)
  end
end

-- Not seen yet: the place of its photo.
local function gap(ui, view, x, y)
  local rgb = view.device.mix(view.look.PAPER, { 40, 24, 16 }, 0.3)
  for i = 0, 32, 6 do
    ui.box(rgb, x + i, y, 3, 1)
    ui.box(rgb, x + i, y + 35, 3, 1)
    ui.box(rgb, x, y + i, 1, 3)
    ui.box(rgb, x + 34, y + i, 1, 3)
  end
end

local function print(ui, view, species, x, y)
  ui.box(view.device.mix(view.look.PAPER, { 40, 24, 16 }, 0.3), x + 1, y + 1, 35, 36)
  ui.box({ 252, 252, 248 }, x, y, 35, 36)
  view.look.scene(ui, view.sceneOf(species), x + 2, y + 2, 31, 25)
end

local function cursor(ui, view, x, y)
  local rgb = view.look.RED
  ui.box(rgb, x - 2, y - 2, 39, 2)
  ui.box(rgb, x - 2, y + 36, 39, 2)
  ui.box(rgb, x - 2, y, 2, 36)
  ui.box(rgb, x + 35, y, 2, 36)
end

local function photo(ui, view, at, x, y)
  local roster = view.roster
  local species = roster.list[at]
  if not species then return end
  local state = view.state(species)
  if state == "unseen" then gap(ui, view, x, y) else print(ui, view, species, x, y) end
  ui.icon(species, x + 1, y - (state == "unseen" and 2 or 4), state == "unseen")
  if at == roster.at then cursor(ui, view, x, y) end
  local caught = state == "caught"
  view.device.middle(ui, ("%03d"):format(roster:number(species)), x + (caught and 13 or 17), y + 24, view.look.PEN)
  if caught then view.device.ball(ui, view.icons, x + 24, y + 27) end
end

local function foot(ui, view)
  local roster, notebook = view.roster, view.look
  view.device.ball(ui, view.icons, 23, 143)
  ui.text(tostring(roster.caught), 33, 140, notebook.RED, true)
  if roster:lines() > roster.rows then
    local w, most = 60, roster:lines() - roster.rows
    ui.box(notebook.RULE, 84, 146, w, 2)
    ui.box(notebook.PENCIL, 84 + math.floor((w - 10) * roster.top / most), 145, 10, 4, 1)
  end
  ui.textTo(206, "START FILTER", 140, roster:filtered() and notebook.RED or notebook.PENCIL)
end

function List.draw(ui, view)
  local roster, notebook = view.roster, view.look
  notebook.binding(ui, view)
  tabs(ui, view)
  notebook.paper(ui, view)
  local species = roster:species()
  if species then
    local caught = view.state(species) == "caught"
    notebook.title(ui, view, view.nameOf(species), roster:number(species), caught, notebook.RED)
  else
    ui.text("NOTHING FITS THE FILTER", 24, 5, notebook.PENCIL, true)
  end
  for i = 0, roster.columns * roster.rows - 1 do
    local column, line = i % roster.columns, math.floor(i / roster.columns)
    photo(ui, view, roster.top * roster.columns + i + 1, X + column * ACROSS, Y + line * DOWN)
  end
  foot(ui, view)
end

return List
