-- The way in and out of the new entry: A on a Pokemon of the game's own
-- lists.  SELECT leaves to the game's own entry, which then works as ever.
-- The entry of a new catch stays the game's.
local Native = {}

local function indexOf(list, value)
  for i, entry in ipairs(list) do if entry == value then return i end end
end

-- FireRed and LeafGreen.  engine = { KantoDex, PokedexData, Dex, Pokemon }.
local ROWS_ON_SCREEN = 9

-- The list's cursor on `species`, for when the list or the game's entry
-- goes on.
local function kantoSelect(engine, species)
  local Pokedex = engine.KantoDex
  local list = engine.PokedexData.getOrderList(Pokedex.currentOrder, Pokedex._dex)
  Pokedex.selectedSpecies = species
  local at = indexOf(list, species)
  if not at then return end
  Pokedex.listCursor, Pokedex.cursor = at, at
  local top = math.min(Pokedex.listScroll, at - 1)
  Pokedex.listScroll = math.max(0, top, at - ROWS_ON_SCREEN)
end

local function kantoList(engine)
  local Pokedex, species = engine.KantoDex, {}
  for _, id in ipairs(engine.PokedexData.getOrderList(Pokedex.currentOrder, Pokedex._dex)) do
    if engine.Dex.isSeen(Pokedex._dex, id) then species[#species + 1] = id end
  end
  local at = indexOf(species, Pokedex.selectedSpecies)
  if not at then species, at = { Pokedex.selectedSpecies }, 1 end
  local list = { species = species, at = at }
  function list.back(i)
    if Pokedex.subScreenPrev == "ordered_list" then kantoSelect(engine, species[i]) end
    Pokedex.page, Pokedex.screen = "list", Pokedex.subScreenPrev
  end
  function list.original(i) kantoSelect(engine, species[i]) end
  return list
end

function Native.installKanto(engine, enabled, open)
  local Pokedex = engine.KantoDex
  local handle = Pokedex.handleInput
  function Pokedex.handleInput(input)
    local before = Pokedex.screen
    handle(input)
    if before ~= "data" and Pokedex.screen == "data" and enabled() then open(kantoList(engine)) end
  end
end

-- Ruby, Sapphire and Emerald, whose list has its Pokemon from 0.
local function hoennList(engine, s)
  local species, places, at = {}, {}, 1
  for i = 0, s.list.count - 1 do
    local item = s.list.items[i]
    if item and item.seen then
      species[#species + 1], places[#places + 1] = engine.HoennDex.speciesOf(item.dexNum), i
      if i == s.selected then at = #species end
    end
  end
  local list = { species = species, at = at }
  function list.back(i)
    s.selected, s.fn = places[i], "exitInfo"
  end
  function list.original(i)
    -- The picture that flew in is of the Pokemon first chosen.
    if places[i] ~= s.selected then s.info.monDone = false end
    s.selected = places[i]
  end
  return list
end

function Native.installHoenn(engine, enabled, open)
  local tasks = engine.HoennDex.tasks
  local move, load = tasks.openInfoAfterMove, tasks.loadInfo
  function tasks.openInfoAfterMove(s, ...)
    s.advDexEntry = enabled()
    return move(s, ...)
  end
  -- The first load after the list's A, once the list has faded out.
  function tasks.loadInfo(s, ...)
    if not s.advDexEntry then return load(s, ...) end
    if s.pal:fadeActive() then return end
    s.advDexEntry = nil
    open(hoennList(engine, s))
  end
end

return Native
