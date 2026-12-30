-- The DexNav's card: one Pokemon of the map, and every way of meeting it
-- there.
local CardView = {}

-- By the engine's type number; Advance Fairy registers Fairy as 18.
local TYPES = {
  [0] = { "NORMAL", 168, 168, 120 }, { "FIGHT", 192, 48, 40 }, { "FLYING", 168, 144, 240 },
  { "POISON", 160, 64, 160 }, { "GROUND", 224, 192, 104 }, { "ROCK", 184, 160, 56 },
  { "BUG", 168, 184, 32 }, { "GHOST", 112, 88, 152 }, { "STEEL", 184, 184, 208 },
  { "???", 104, 160, 144 }, { "FIRE", 240, 128, 48 }, { "WATER", 104, 144, 240 },
  { "GRASS", 120, 200, 80 }, { "ELECTR", 248, 208, 48 }, { "PSYCHC", 248, 88, 136 },
  { "ICE", 152, 216, 216 }, { "DRAGON", 112, 56, 248 }, { "DARK", 112, 88, 72 },
  { "FAIRY", 238, 153, 172 },
}
local STATES = { caught = "CAUGHT", seen = "SEEN, NOT CAUGHT", unseen = "NOT SEEN YET" }
local WHEN = { morning = "IN THE MORNING", day = "MORE BY DAY", night = "MORE AT NIGHT" }
local SHADE = { 0, 0, 0, 0.35 }
local WAYS_SHOWN, WAY_H, X = 4, 11, 82

local function head(ui, view, way)
  ui.box(ui.DARK, 0, 0, 240, 19)
  ui.text(view.title, 6, 2, ui.WHITE)
  local def, w = view.icons.WAYS[way.key], ui.width(way.label, true) + 26
  ui.frame(def.edge, def.tile, 236 - w, 1, w, 17)
  ui.drawing(def, 240 - w, 3)
  ui.text(way.label, 254 - w, 3, ui.INK, true)
end

local function types(ui, pair)
  local x, last = X, nil
  for _, id in ipairs(pair) do
    if id ~= last then
      local def = TYPES[id] or TYPES[9]
      ui.box({ def[2], def[3], def[4] }, x, 39, 40, 13, 3)
      ui.text(def[1], x + 20 - math.floor(ui.width(def[1], true) / 2), 39, ui.WHITE, true, SHADE)
      x, last = x + 44, id
    end
  end
end

-- The chain's count and what it gives, lit once reached.
local function chain(ui, view, row)
  local count = view.chain(row.lives or row.species)
  if not count then return end
  ui.text("CHAIN x" .. count, X, 79, count > 0 and ui.INK or ui.GREY, true)
  for i, mark in ipairs(view.marks) do
    local x, lit = 112 + i * 25, count >= mark[2]
    ui.box(lit and ui.GREEN or ui.EDGE, x, 80, 23, 12, 2)
    ui.text(mark[1], x + 12 - math.floor(ui.width(mark[1], true) / 2), 79, lit and ui.WHITE or ui.GREY, true)
  end
end

-- The one it evolved from by WILD SCALING, and SELECT, that calls it.
local function base(ui, view, row)
  if not row.base then return end
  ui.frame(ui.EDGE, ui.PANEL, 170, 22, 64, 30)
  ui.icon(row.base, 168, 19, view.state(row.base) == "unseen")
  local callable = view.calls() and not view.refusal
  if view.calls() then
    ui.box(callable and ui.GREEN or ui.EDGE, 197, 25, 34, 12, 2)
    ui.text("SELECT", 214 - math.floor(ui.width("SELECT", true) / 2), 24, callable and ui.WHITE or ui.GREY, true)
  end
  ui.text("BASE", 214 - math.floor(ui.width("BASE", true) / 2), view.calls() and 37 or 30, ui.INK, true)
end

local function who(ui, view, row)
  local state = view.state(row.species)
  ui.frame(ui.EDGE, ui.WHITE, 6, 24, 68, 68)
  ui.picture(row.species, 8, 26, state == "unseen")
  ui.text(view.name(row.species), X, 23, ui.INK)
  if state ~= "unseen" then types(ui, view.types(row.species)) end
  ui.text(view.levels(row), X, 54, ui.INK, true)
  ui.text(STATES[state], X, 66, state == "caught" and ui.GREEN or ui.GREY, true)
  if row.side then
    local text = WHEN[row.side]
    ui.textTo(234, text, 66, ui.INK)
    ui.drawing(view.icons.HOURS[row.side], 224 - ui.width(text, true), 70)
  end
  if row.guest then ui.textTo(234, "GUEST: ADDED BY WILD", 54, ui.ORANGE) end
  base(ui, view, row)
  chain(ui, view, row)
end

-- The first of `list` to show, so that the way at hand is among them.
local function firstShown(list, way)
  for i, meeting in ipairs(list) do
    if meeting.way == way then return math.max(1, i - WAYS_SHOWN + 1) end
  end
  return 1
end

local function ways(ui, view, way, row)
  ui.box(ui.LINE, 6, 96, 228, 1)
  local list = view.meeting(row.species)
  local from = firstShown(list, way)
  for i = from, math.min(#list, from + WAYS_SHOWN - 1) do
    local meeting, y = list[i], 98 + (i - from) * WAY_H
    local ink = meeting.way == way and ui.INK or ui.GREY
    ui.text(meeting.way.label, 8, y, ink, true)
    ui.text(view.levels(meeting.row), 76, y, ink, true)
    ui.share(130, y + 5, 70, meeting.row.share)
    ui.text(view.percent(meeting.row.share), 206, y, ink, true)
  end
end

-- What A does, or why it cannot, in the middle of the foot.
local function call(ui, refusal)
  local text = refusal or "{A_BUTTON} CALL"
  ui.text(text, 120 - math.floor(ui.width(text, true) / 2), 146, refusal and ui.ORANGE or ui.INK, true)
end

local function foot(ui, view)
  ui.box(ui.PANEL, 0, 146, 240, 14)
  ui.box(ui.EDGE, 0, 146, 240, 1)
  ui.text("{DPAD_LEFTRIGHT} NEXT", 6, 146, ui.GREY, true)
  if view.calls() then call(ui, view.refusal) end
  ui.text("{B_BUTTON} BACK", 196, 146, ui.GREY, true)
end

function CardView.draw(ui, view)
  local way, row = view.cursor:at()
  ui.box(ui.WHITE, 0, 0, 240, 160)
  head(ui, view, way)
  who(ui, view, row)
  ways(ui, view, way, row)
  foot(ui, view)
end

return CardView
