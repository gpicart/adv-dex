-- The DexNav: its row in the START menu, after the Pokedex and until the
-- PokeNav takes it in (PokeNav.lua), and its two screens, the map's Pokemon
-- (AreaView.lua) and the card of one of them (CardView.lua), from where A
-- calls it (Call.lua).
local DexNav = {}

DexNav.LAYER = "adv_dexnav"

-- The map's Pokemon as they come at `hour`, the cursor on the one it was on.
local function showHour(m, env, view, hour)
  local way, row
  if view.cursor then way, row = view.cursor:at() end
  view.hour, view.ways = hour, env.ways(hour)
  view.cursor = m.Cursor.new(view.ways)
  if row then view.cursor:seek(way.key, row.species) end
end

-- The ways of every part of the day, one after the other.
local function wholeDay(env, view)
  if not view.byHour then return view.ways end
  local out = {}
  for _, part in ipairs(view.parts) do
    for _, way in ipairs(env.ways(part)) do out[#out + 1] = way end
  end
  return out
end

-- What the two screens draw.  `env` is the game as main.lua hands it.
function DexNav.view(m, env)
  local Pokemon, now = env.Pokemon, env.hour()
  local view = { title = env.title(), icons = m["shared.Icons"], state = env.state, now = now,
    percent = m["shared.Ways"].percent, levels = m["shared.Ways"].levels, types = Pokemon.types }
  showHour(m, env, view, now)
  local ways = view.ways
  view.onSelect = env.select.get
  view.waysNow, view.parts = ways, env.parts()
  view.byHour = now ~= nil and m["shared.Ways"].hourMatters(ways)
  view.calls, view.chain, view.marks = env.calls, env.chain, m.Chain.MARKS
  view.own, view.all = m["shared.Ways"].count(wholeDay(env, view), function(species)
    return env.state(species) == "caught"
  end)
  function view.name(species) return env.state(species) == "unseen" and "?????" or Pokemon.name(species) end
  function view.meeting(species) return m["shared.Ways"].meeting(view.ways, species) end
  return view
end

local ARROWS = { left = { "sideways", -1 }, right = { "sideways", 1 }, up = { "vertical", -1 },
  down = { "vertical", 1 } }

-- The d-pad: the whole area, or on the card the one before and the next.
local function move(screen, input, onCard)
  for button, arrow in pairs(ARROWS) do
    if input:wasPressed(button) and not (onCard and arrow[1] == "vertical") then
      screen.view.cursor[arrow[1]](screen.view.cursor, arrow[2])
      return true
    end
  end
end

-- The row under the cursor as it is at the game's hour; nil when it does not
-- come out now.
local function rowNow(m, view)
  local way, row = view.cursor:at()
  for _, meeting in ipairs(m["shared.Ways"].meeting(view.waysNow, row.species)) do
    if meeting.way.key == way.key then return meeting.row end
  end
end

-- Why the Pokemon on the card cannot be called, in words; nil when it can.
local function readRefusal(m, env, view)
  local Call, way = m.Call, view.cursor:at()
  view.refusal = nil
  if not env.calls() then return end
  local reason = "hour"
  if rowNow(m, view) then reason = Call.refusal(way.key, env.around()) end
  view.refusal = Call.REFUSALS[reason]
end

-- A on the card: the battle, when calls are on and nothing stands in the way.
-- SELECT: with the one it evolved from (`base`), when there is one.
local function call(m, env, view, base)
  if not env.calls() or base and not select(2, view.cursor:at()).base then return end
  if view.refusal then return env.sound("SE_FAILURE") end
  env.sound("SE_SELECT")
  local row = rowNow(m, view)
  local encounter = base and row.base and m.Call.base or m.Call.encounter
  env.fight(DexNav.LAYER, encounter(row, env.random))
end

-- SELECT: the next part of the day, to look at; the game's hour stays.
local function otherHour(m, env, view)
  if not view.byHour then return false end
  for i, part in ipairs(view.parts) do
    if part == view.hour then
      showHour(m, env, view, view.parts[i % #view.parts + 1])
      return true
    end
  end
end

-- START: the DexNav on the map's SELECT or off it, and the foot says which.
local function assign(env, view)
  env.select.toggle()
  view.notice = env.select.get() and "SELECT on the map now opens it." or "SELECT on the map is free again."
  return true
end

-- The area's own buttons; true when one did something.
local function areaButton(m, env, view, input)
  if input:wasPressed("select") then return otherHour(m, env, view) end
  if input:wasPressed("start") then return assign(env, view) end
end

-- The screen as a layer of the engine's menus.  `held`: SELECT opened it, and
-- that press is not one of its own.
function DexNav.screen(m, env, held)
  local screen = { view = DexNav.view(m, env), card = false }
  function screen.draw()
    local view = screen.card and m.CardView or m.AreaView
    view.draw(env.ui, screen.view)
    love.graphics.setColor(1, 1, 1, 1)
  end
  local function openCard()
    screen.card = true
    readRefusal(m, env, screen.view)
  end
  local function back()
    if screen.card then screen.card = false else env.close(DexNav.LAYER) end
  end
  function screen.handleInput(input)
    if held and input:wasPressed("select") then return end
    held = false
    if input:wasPressed("a") and screen.card then return call(m, env, screen.view) end
    if input:wasPressed("select") and screen.card then return call(m, env, screen.view, true) end
    if not screen.card and areaButton(m, env, screen.view, input) then
      return env.sound("SE_SELECT")
    end
    if input:wasPressed("b") then
      back()
    elseif input:wasPressed("a") and screen.view.all > 0 then
      openCard()
    elseif move(screen, input, screen.card) then
      if screen.card then openCard() end
    else
      return
    end
    screen.view.notice = nil
    env.sound("SE_SELECT")
  end
  return screen
end

-- `items` with the DEXNAV row after the Pokedex's: none before the Pokedex,
-- nor once Hoenn's PokeNav has it.
function DexNav.withRow(items, open)
  for _, item in ipairs(items) do
    if item.id == "pokenav" then return items end
  end
  for i, item in ipairs(items) do
    if item.id == "pokedex" then
      table.insert(items, i + 1, { id = "dexnav", label = "DEXNAV", onSelect = function() open() end })
      break
    end
  end
  return items
end

-- `m`, the mod's modules; `hooks`, the mod's; `enabled()`, DEXNAV's value.
-- Answers what opens it, `held` when SELECT does.
function DexNav.install(m, env, hooks, enabled)
  local function open(held) env.open(DexNav.LAYER, DexNav.screen(m, env, held)) end
  hooks:wrap("ui.start_menu.items", function(next, game, items)
    items = next(game, items)
    if type(items) ~= "table" or not enabled() then return items end
    return DexNav.withRow(items, open)
  end)
  return open
end

return DexNav
