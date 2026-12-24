-- The new Pokedex: the device closed, with the list on its cover, a swipe to
-- the entry of the one chosen (Entry.lua), and the filters on START.
local Pokedex = {}

Pokedex.LAYER = "adv_dex_pokedex"

-- Frames a direction is held before it repeats, and between repeats.
local WAIT, AGAIN = 16, 4
local STEPS = { left = -1, right = 1, up = -8, down = 8 }

-- A direction pressed now, or held long enough.
local function direction(screen, input)
  for button, step in pairs(STEPS) do
    if input:wasPressed(button) then
      screen.held = { button = button, frames = 0 }
      return step
    end
  end
  local held = screen.held
  if not (held and input:isDown(held.button)) then
    screen.held = nil
    return nil
  end
  held.frames = held.frames + 1
  if held.frames >= WAIT and (held.frames - WAIT) % AGAIN == 0 then return STEPS[held.button] end
end

local function coverView(m, env, roster)
  local view = { device = m["dex.Device"], icons = m["nav.Icons"], roster = roster, state = env.state,
    theme = m["dex.Device"].theme(env.game().id), typesOf = env.Pokemon.types, filters = {} }
  function view.nameOf(species) return env.state(species) == "unseen" and "?????" or env.Pokemon.name(species) end
  for _, filter in ipairs(m["dex.Roster"].FILTERS) do
    if filter.key ~= "dex" or #roster.values.dex > 1 then view.filters[#view.filters + 1] = filter end
  end
  return view
end

local function newRoster(m, env)
  local names = {}
  for id = 0, 18 do
    if id ~= 9 and (id < 18 or env.hasFairy()) then names[#names + 1] = { id, m["dex.Device"].TYPES[id][1] } end
  end
  return m["dex.Roster"].new({ dexes = env.dexes(), state = env.state, types = env.Pokemon.types,
    name = env.Pokemon.name, typeNames = names })
end

-- The filters' panel: UP and DOWN choose the row, LEFT and RIGHT its value.
local function filterInput(screen, env, input)
  local roster, rows = screen.roster, screen.view.filters
  if input:wasPressed("select") then
    roster:clear()
  elseif input:wasPressed("b") or input:wasPressed("a") or input:wasPressed("start") then
    screen.filter = nil
  else
    local step = direction(screen, input)
    if not step then return end
    if math.abs(step) == 1 then
      roster:turn(rows[screen.filter].key, step)
    else
      screen.filter = (screen.filter - 1 + step / 8) % #rows + 1
    end
  end
  env.sound("SE_SELECT")
end

local function drawCover(m, env, screen)
  m["dex.Cover"].draw(env.ui, screen.view)
  love.graphics.setColor(1, 1, 1, 1)
end

local function swipe(m, env, screen, opening)
  local entry = screen.entry
  screen.swipe = m["dex.Swipe"].new(function() drawCover(m, env, screen) end, entry.draw, opening)
  env.sound("SE_PIN")
end

-- The entry of the one under the cursor.
local function open(m, env, screen)
  local roster = screen.roster
  local species, at = roster:known()
  if not at then return env.sound("SE_FAILURE") end
  local list = { species = species, at = at }
  function list.number(id) return roster:number(id) end
  function list.back(i)
    roster:find(species[i])
    swipe(m, env, screen, false)
  end
  function list.original(i) env.originalEntry(species[i], roster.pick.dex == 2) end
  screen.entry = m["dex.Entry"].screen(m, env, list)
  swipe(m, env, screen, true)
end

local function close(env, screen)
  env.remember(screen.roster:species(), screen.roster.pick.dex)
  env.close(Pokedex.LAYER)
  env.sound("SE_PC_OFF")
  if screen.onClose then screen.onClose() end
end

local function coverInput(m, env, screen, input)
  local roster = screen.roster
  if input:wasPressed("b") then return close(env, screen) end
  if input:wasPressed("a") then return open(m, env, screen) end
  if input:wasPressed("select") then return env.original() end
  if input:wasPressed("start") then
    screen.filter = 1
    return env.sound("SE_SELECT")
  end
  local turn = input:wasPressed("l") and -1 or input:wasPressed("r") and 1
  if turn then return roster:turn("dex", turn) and env.sound("SE_SELECT") end
  local step = direction(screen, input)
  if step and roster:move(step) then env.sound("SE_SELECT") end
end

-- The whole of it as one layer of the engine's menus.
function Pokedex.screen(m, env, onClose)
  local roster = newRoster(m, env)
  local species, dex = env.recall()
  if dex and roster.values.dex[dex] then roster:turn("dex", dex - 1) end
  if species then roster:find(species) end
  local screen = { roster = roster, view = coverView(m, env, roster), onClose = onClose }

  function screen.draw()
    if screen.swipe then return m["dex.Swipe"].draw(screen.swipe) end
    if screen.entry then return screen.entry.draw() end
    drawCover(m, env, screen)
    if screen.filter then m["dex.Cover"].drawFilters(env.ui, screen.view, screen.filter) end
    love.graphics.setColor(1, 1, 1, 1)
  end
  function screen.update(dt)
    if not (screen.swipe and m["dex.Swipe"].update(screen.swipe, dt)) then return end
    if not screen.swipe.opening then screen.entry = nil end
    screen.swipe = nil
  end
  function screen.handleInput(input)
    if screen.swipe then return end
    if screen.entry then return screen.entry.handleInput(input) end
    if screen.filter then return filterInput(screen, env, input) end
    coverInput(m, env, screen, input)
  end
  return screen
end

function Pokedex.open(m, env, onClose) env.open(Pokedex.LAYER, Pokedex.screen(m, env, onClose)) end

return Pokedex
