-- The new Pokedex's entry: one Pokemon and its five tabs.  LEFT and RIGHT
-- turn the tabs, UP and DOWN go through the list it was opened from, and A
-- is the next page, the next place of the map or its cry.  SELECT turns WHERE
-- from the map to the list, and INFO to the size beside the player; L and R
-- turn WHERE to another region, which stays for the next Pokemon.  The one
-- of a new catch (NewEntry.lua) is alone, and A leaves it once all is read.
local Entry = {}

Entry.TABS = { "INFO", "WHERE", "STATS", "EVO", "MOVES" }

-- Tabs that say what only the ones caught tell.
local CAUGHT_ONLY = { STATS = true, MOVES = true }

-- What each tab says about a Pokemon, asked for when it is first shown.
local function reader(m, env, view)
  local Facts, read = m["dex.Facts"], {}
  function read.INFO(species)
    local info = Facts.info(env, species)
    info.lines = Facts.wrap(info.text, view.skin.textWidth, function(text) return env.ui.width(text, true) end)
    return info
  end
  function read.WHERE(species) return env.shelf:pages(env.where(species), view.skin.rows.WHERE) end
  function read.STATS(species) return Facts.stats(env, species) end
  function read.EVO(species) return env.family.steps(species) end
  function read.MOVES(species) return Facts.moves(env, species) end
  return function()
    local tab = view.tab
    if view.said[tab] == nil then view.said[tab] = read[tab](view.species) end
    return view.said[tab]
  end
end

-- What the map and the size ask for, once for each Pokemon.
local function addPictures(m, env, view)
  local atlas
  view.within = m["dex.MapPage"].within
  function view.onMap() return view.tab == "WHERE" and not view.listed end
  function view.spots()
    atlas = atlas or env.atlas()
    view.atlas = atlas
    view.found = view.found or m["dex.Spots"].new(atlas, env.where(view.species), env.regions(), view.region)
    return view.found
  end
  function view.compared()
    view.beside = view.beside or m["dex.Facts"].compare(env, view.species, m["dex.SizePage"].scale)
    return view.beside
  end
end

function Entry.view(m, env, list, skin)
  local view = {
    skin = skin, look = skin.look, tile = m["dex.Pages"].tile, banner = m["dex.Pages"].banner, sceneOf = env.scene,
    shape = m["dex.Family"].shape,
    device = m["dex.Device"], icons = m["shared.Icons"], marks = m["dex.Marks"], tabs = Entry.TABS, tab = "INFO",
    best = m["dex.Where"].best, top = 0, theme = skin.theme(list.game or env.game().id), state = env.state,
    percent = m["shared.Ways"].percent, levels = m["shared.Ways"].levels, fresh = list.fresh,
  }
  function view.nameOf(species) return env.state(species) == "unseen" and "?????" or env.Pokemon.name(species) end
  function view.show(species)
    view.species, view.top, view.said, view.found, view.beside = species, 0, {}, nil, nil
    view.name, view.number = env.Pokemon.name(species), list.number(species)
    view.types, view.caught = env.Pokemon.types(species), env.state(species) == "caught"
    view.size = view.size and view.caught
  end
  view.page = reader(m, env, view)
  addPictures(m, env, view)
  function view.locked() return CAUGHT_ONLY[view.tab] and not view.caught end
  return view
end

-- Where each region of the list starts, by its id, and the one on the screen.
local function headsOf(view)
  local heads, open = {}, nil
  for i, row in ipairs(view.page()) do
    if row.title and row.region then
      heads[row.region] = heads[row.region] or i - 1
      if i - 1 <= view.top then open = row.region end
    end
  end
  return heads, open
end

-- A tab from its top; WHERE's list, from the region that is open.
local function toTop(view)
  view.top = 0
  if not (view.region and view.listed and view.tab == "WHERE") then return end
  view.top = headsOf(view)[view.region] or 0
end

local function turn(view, step)
  local at = 1
  for i, name in ipairs(view.tabs) do if name == view.tab then at = i end end
  view.tab, view.reading, view.size = view.tabs[(at - 1 + step) % #view.tabs + 1], false, false
  toTop(view)
end

-- WHERE's other region, `step` away: on the list, one that is in it.  False
-- where there is none.
local function turnRegion(view, step)
  if view.tab ~= "WHERE" then return false end
  local spots, heads, open = view.spots(), nil, nil
  if view.listed then
    heads, open = headsOf(view)
    if not open then return false end
    spots:go(open)
  end
  repeat
    if not spots:turn(step) then return false end
  until not heads or heads[spots.region.id]
  view.region = spots.region.id
  if heads then view.top = heads[view.region] end
  return not heads or view.region ~= open
end

-- The other face of a tab; false on one without it.
local function flip(view)
  if view.tab == "WHERE" then
    view.listed = not view.listed
    toTop(view)
  elseif view.tab == "INFO" and view.caught then
    view.size = not view.size
  else
    return false
  end
  return true
end

-- The next page of a long tab, the first after the last, or the text of a
-- model that leaves it for A; false when it is all there, or all read of a
-- new catch's.
local function nextPage(view)
  if view.size then return false end
  if view.onMap() then return not view.fresh and view.spots():next() end
  if view.skin.textOnA and view.tab == "INFO" then
    if view.reading and view.fresh then return false end
    view.reading = not view.reading
    return true
  end
  local fit = view.skin.rows[view.tab]
  local count = fit and not view.locked() and #view.page() or 0
  if count <= (fit or 0) or (view.fresh and view.top + fit >= count) then return false end
  view.top = view.top + fit
  if view.top >= count then view.top = 0 end
  return true
end

-- The entry as a screen: { draw, handleInput }.
--   list = { species = { ... }, at, number(species), back(at), game }:
--   the Pokemon to go through, the first one shown, their numbers, what B
--   leaves to, and the game whose colours it has; `fresh`, a new catch's;
--   `skin`, its model's look (Skins.lua).
function Entry.screen(m, env, list, skin)
  local view = Entry.view(m, env, list, skin)
  local screen = { view = view, at = list.at }
  view.show(list.species[screen.at])
  env.cry(view.species)

  local function go(step)
    local species = list.species[screen.at + step]
    if not species then return end
    screen.at = screen.at + step
    view.show(species)
    toTop(view)
    env.sound("SE_SELECT")
    env.cry(species)
  end
  local function leave()
    env.sound("SE_SELECT")
    if view.size then return flip(view) end
    list.back(screen.at)
  end
  local function confirm()
    if nextPage(view) then return env.sound("SE_SELECT") end
    if view.fresh then leave() else env.cry(view.species) end
  end
  local function sideways(step)
    turn(view, step)
    env.sound("SE_SELECT")
  end
  local function across(step) return turnRegion(view, step) and env.sound("SE_SELECT") end
  local function other() return flip(view) and env.sound("SE_SELECT") end
  local BUTTONS = {
    { "b", leave }, { "a", confirm }, { "select", other },
    { "l", across, -1 }, { "r", across, 1 },
    { "left", sideways, -1 }, { "right", sideways, 1 }, { "up", go, -1 }, { "down", go, 1 },
  }

  function screen.draw()
    skin.entry(env.ui, view)
    love.graphics.setColor(1, 1, 1, 1)
  end
  function screen.handleInput(input)
    for _, button in ipairs(BUTTONS) do
      if input:wasPressed(button[1]) then return button[2](button[3]) end
    end
  end
  return screen
end

return Entry
