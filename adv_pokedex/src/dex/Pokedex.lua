-- The new Pokedex: closed, with the list on its cover, a swipe to the entry
-- of the one chosen (Entry.lua), and the filters on START.  How it looks is
-- its model's (Skins.lua).
local Pokedex = {}

Pokedex.LAYER = "adv_pokedex"

-- Frames a direction is held before it repeats, and between repeats.
local WAIT, AGAIN = 16, 4
-- Across and down.
local STEPS = { left = { -1, 0 }, right = { 1, 0 }, up = { 0, -1 }, down = { 0, 1 } }

-- A direction pressed now, or held long enough: its steps across and down.
local function direction(screen, input)
  for button, step in pairs(STEPS) do
    if input:wasPressed(button) then
      screen.held = { button = button, frames = 0 }
      return step[1], step[2]
    end
  end
  local held = screen.held
  if not (held and input:isDown(held.button)) then
    screen.held = nil
    return nil
  end
  held.frames = held.frames + 1
  if held.frames >= WAIT and (held.frames - WAIT) % AGAIN == 0 then return unpack(STEPS[held.button]) end
end

local function coverView(m, env, roster, skin)
  local view = { device = m["dex.Device"], icons = m["shared.Icons"], roster = roster, state = env.state,
    typesOf = env.Pokemon.types, look = skin.look,
    sceneOf = env.scene, filters = {} }
  function view.nameOf(species) return env.state(species) == "unseen" and "?????" or env.Pokemon.name(species) end
  for _, filter in ipairs(m["dex.Roster"].FILTERS) do
    if filter.key ~= "dex" or #roster.values.dex > 1 then view.filters[#view.filters + 1] = filter end
  end
  return view
end

-- The dex on the cover, and the game whose colours it has.
local function onCover(screen) return screen.dexes[screen.roster.pick.dex] end
local function gameOf(env, dex) return dex.book and dex.book.game or env.game().id end

local function newRoster(m, env, skin, dexes)
  local names = {}
  for id = 0, 18 do
    if id ~= 9 and (id < 18 or env.hasFairy()) then names[#names + 1] = { id, m["dex.Device"].TYPES[id][1] } end
  end
  return m["dex.Roster"].new({ dexes = dexes, state = env.state, types = env.Pokemon.types,
    name = env.Pokemon.name, typeNames = names, columns = skin.columns, rows = skin.lines })
end

-- The filters' panel: UP and DOWN choose the row, LEFT and RIGHT its value.
local function filterInput(screen, env, input)
  local roster, rows = screen.roster, screen.view.filters
  if input:wasPressed("select") then
    roster:clear()
  elseif input:wasPressed("b") or input:wasPressed("a") or input:wasPressed("start") then
    screen.filter = nil
  else
    local across, down = direction(screen, input)
    if not across then return end
    if across ~= 0 then
      roster:turn(rows[screen.filter].key, across)
    else
      screen.filter = (screen.filter - 1 + down) % #rows + 1
    end
  end
  env.sound("SE_SELECT")
end

local function drawCover(env, screen)
  screen.view.theme = screen.skin.theme(gameOf(env, onCover(screen)))
  screen.skin.cover(env.ui, screen.view)
  love.graphics.setColor(1, 1, 1, 1)
end

local function swipe(m, env, screen, opening)
  local entry = screen.entry
  screen.swipe = m["dex.Swipe"].new(function() drawCover(env, screen) end, entry.draw, opening)
  env.sound("SE_PIN")
end

-- The entry of the one under the cursor.
local function open(m, env, screen)
  local roster = screen.roster
  local species, at = roster:known()
  if not at then return env.sound("SE_FAILURE") end
  local dex = onCover(screen)
  local list = { species = species, at = at, game = gameOf(env, dex) }
  function list.number(id) return roster:number(id) end
  function list.back(i)
    roster:find(species[i])
    swipe(m, env, screen, false)
  end
  function list.original(i)
    if dex.book then dex.book.open() end
    env.originalEntry(species[i], dex.national)
  end
  screen.entry = m["dex.Entry"].screen(m, env, list, screen.skin)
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
  if input:wasPressed("select") then
    local dex = onCover(screen)
    if dex.book then dex.book.open() end
    return env.original()
  end
  if input:wasPressed("start") then
    screen.filter = 1
    return env.sound("SE_SELECT")
  end
  local turn = input:wasPressed("l") and -1 or input:wasPressed("r") and 1
  if turn then return roster:turn("dex", turn) and env.sound("SE_SELECT") end
  local across, down = direction(screen, input)
  if across and roster:move(across + down * roster.columns) then env.sound("SE_SELECT") end
end

-- The whole of it as one layer of the engine's menus.
function Pokedex.screen(m, env, onClose)
  local skin = m["dex.Skins"].of(m, env.style())
  local dexes = env.dexes()
  local roster = newRoster(m, env, skin, dexes)
  local species, dex = env.recall()
  if dex and roster.values.dex[dex] then roster:turn("dex", dex - 1) end
  if species then roster:find(species) end
  local screen = { roster = roster, dexes = dexes, view = coverView(m, env, roster, skin),
    onClose = onClose, skin = skin, news = env.news() }

  function screen.draw()
    if screen.swipe then return m["dex.Swipe"].draw(screen.swipe) end
    if screen.entry then return screen.entry.draw() end
    drawCover(env, screen)
    if screen.news then m["dex.Cover"].drawNews(env.ui, screen.view, screen.news) end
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
    if screen.news and input:wasPressed("a") then
      screen.news = nil
      return env.sound("SE_SELECT")
    end
    coverInput(m, env, screen, input)
  end
  return screen
end

function Pokedex.open(m, env, onClose) env.open(Pokedex.LAYER, Pokedex.screen(m, env, onClose)) end

return Pokedex
