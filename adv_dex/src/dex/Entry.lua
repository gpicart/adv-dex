-- The new Pokedex's entry: one Pokemon and its five tabs.  LEFT and RIGHT
-- turn the tabs, UP and DOWN go through the list it was opened from, A is
-- the next page or its cry, and SELECT the game's own entry.
local Entry = {}

Entry.LAYER = "adv_dex_entry"
Entry.TABS = { "INFO", "WHERE", "STATS", "EVO", "MOVES" }

-- Tabs that say what only the ones caught tell.
local CAUGHT_ONLY = { STATS = true, MOVES = true }

-- What each tab says about a Pokemon, asked for when it is first shown.
local function reader(m, env, view)
  local Facts, read = m["dex.Facts"], {}
  function read.INFO(species)
    local info = Facts.info(env, species)
    info.lines = Facts.wrap(info.text, 144, function(text) return env.ui.width(text, true) end)
    return info
  end
  function read.WHERE(species) return env.where(species) end
  function read.STATS(species) return Facts.stats(env, species) end
  function read.EVO(species) return env.family.steps(species) end
  function read.MOVES(species) return Facts.moves(env, species) end
  return function()
    local tab = view.tab
    if view.said[tab] == nil then view.said[tab] = read[tab](view.species) end
    return view.said[tab]
  end
end

function Entry.view(m, env)
  local view = {
    device = m["dex.Device"], icons = m["nav.Icons"], marks = m["dex.Marks"], tabs = Entry.TABS, tab = "INFO",
    top = 0, theme = m["dex.Device"].theme(env.game().id), state = env.state,
    percent = m["nav.DexNav"].percent, levels = m["nav.DexNav"].levels,
  }
  function view.nameOf(species) return env.state(species) == "unseen" and "?????" or env.Pokemon.name(species) end
  function view.show(species)
    view.species, view.top, view.said = species, 0, {}
    view.name, view.number = env.Pokemon.name(species), env.Pokemon.national(species)
    view.types, view.caught = env.Pokemon.types(species), env.state(species) == "caught"
  end
  view.page = reader(m, env, view)
  function view.locked() return CAUGHT_ONLY[view.tab] and not view.caught end
  return view
end

local function draw(m, env, view)
  view.device.draw(env.ui, view)
  if view.locked() then
    view.device.middle(env.ui, "CATCH IT TO SEE THEM", 162, 76, env.ui.INK)
  elseif view.tab == "STATS" then
    m["dex.StatsPage"].draw(env.ui, view, view.page())
  else
    m["dex.Pages"][view.tab](env.ui, view, view.page())
  end
  love.graphics.setColor(1, 1, 1, 1)
end

local function turn(view, step)
  local at = 1
  for i, name in ipairs(view.tabs) do if name == view.tab then at = i end end
  view.tab, view.top = view.tabs[(at - 1 + step) % #view.tabs + 1], 0
end

-- The next page of a long tab, the first after the last; false when it all
-- fits.
local function nextPage(m, view)
  local fit = m["dex.Pages"].ROWS[view.tab]
  local count = fit and not view.locked() and #view.page() or 0
  if count <= (fit or 0) then return false end
  view.top = view.top + fit
  if view.top >= count then view.top = 0 end
  return true
end

-- The entry as a layer of the engine's menus.
--   list = { species = { ... }, at, back(at), original(at) }: the Pokemon to
--   go through, the first one shown, and what B and SELECT leave to.
function Entry.screen(m, env, list)
  local view = Entry.view(m, env)
  local screen = { view = view, at = list.at }
  view.show(list.species[screen.at])
  env.cry(view.species)

  local function go(step)
    local species = list.species[screen.at + step]
    if not species then return end
    screen.at = screen.at + step
    view.show(species)
    env.sound("SE_SELECT")
    env.cry(species)
  end
  local function leave(way)
    env.close(Entry.LAYER)
    env.sound("SE_SELECT")
    list[way](screen.at)
  end
  local function confirm()
    if nextPage(m, view) then env.sound("SE_SELECT") else env.cry(view.species) end
  end
  local function sideways(step)
    turn(view, step)
    env.sound("SE_SELECT")
  end
  local BUTTONS = {
    { "b", leave, "back" }, { "select", leave, "original" }, { "a", confirm },
    { "left", sideways, -1 }, { "right", sideways, 1 }, { "up", go, -1 }, { "down", go, 1 },
  }

  function screen.draw() draw(m, env, view) end
  function screen.handleInput(input)
    for _, button in ipairs(BUTTONS) do
      if input:wasPressed(button[1]) then return button[2](button[3]) end
    end
  end
  return screen
end

function Entry.open(m, env, list) env.open(Entry.LAYER, Entry.screen(m, env, list)) end

return Entry
