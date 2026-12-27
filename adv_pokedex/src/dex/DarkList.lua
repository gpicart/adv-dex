-- The dark model's list: 4x4 miniatures beside the one under the cursor,
-- twice its size.
local List = {}

local X, Y, CELL = 5, 23, 30

local function miniature(ui, view, at, x, y)
  local roster = view.roster
  local species = roster.list[at]
  if not species then return end
  local on, state = at == roster.at, view.state(species)
  view.look.pane(x, y, 28, 28, on and view.accent.main, on and 1 or 0.7)
  if on then
    ui.box(ui.WHITE, x, y, 28, 1)
    ui.box(ui.WHITE, x, y + 27, 28, 1)
    ui.box(ui.WHITE, x, y, 1, 28)
    ui.box(ui.WHITE, x + 27, y, 1, 28)
  end
  ui.icon(species, x - 2, y - 5, state == "unseen")
  if state == "caught" then view.device.ball(ui, view.icons, x + 19, y + 19) end
end

local function scrollbar(ui, view)
  local roster = view.roster
  local lines = roster:lines()
  if lines <= roster.rows then return end
  local h = math.max(10, math.floor(116 * roster.rows / lines))
  view.look.pane(126, 24, 3, 116, nil, 0.7)
  ui.box(view.accent.light, 126, 24 + math.floor((116 - h) * roster.top / (lines - roster.rows) + 0.5), 3, h, 1)
end

-- Where the dexes' names go, each { name, x, w }, and the ball of the caught
-- ones after them.
function List.tabs(names, width)
  local room, x, out = #names > 3 and 7 or #names > 2 and 9 or 14, 0, {}
  for i, name in ipairs(names) do
    out[i] = { name = name, x = x, w = width(name) + room }
    x = x + out[i].w
  end
  return out, math.max(116, x + 3)
end

local function foot(ui, view)
  local roster = view.roster
  local tabs, ball = List.tabs(roster.values.dex, function(name) return ui.width(name, true) end)
  ui.box(view.look.BLACK, 0, 145, 240, 15)
  for i, tab in ipairs(tabs) do
    view.look.word(ui, view, tab.name, tab.x, tab.w, i == roster.pick.dex and view.accent.main)
  end
  view.device.ball(ui, view.icons, ball, 149)
  ui.text(tostring(roster.caught), ball + 11, 146, ui.WHITE, true)
  ui.textTo(236, "START FILTER", 146, roster:filtered() and view.look.GUEST or view.look.SOFT)
end

function List.draw(ui, view)
  local roster, look = view.roster, view.look
  local species = roster:species()
  local seen = species and view.state(species) ~= "unseen"
  view.accent = look.accent(view.device, seen and view.typesOf(species))
  look.night(ui, view, view.accent, seen and 1 or 0.6)
  if species then look.big(ui, species, 1, not seen) end
  look.head(ui, view, view.accent, species and view.nameOf(species) or "NOTHING FITS THE FILTER",
    species and roster:number(species), species and view.state(species) == "caught")
  for i = 0, roster.columns * roster.rows - 1 do
    miniature(ui, view, roster.top * roster.columns + i + 1, X + i % roster.columns * CELL,
      Y + math.floor(i / roster.columns) * CELL)
  end
  scrollbar(ui, view)
  foot(ui, view)
end

return List
