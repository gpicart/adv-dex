-- The new Pokedex in the place of the game's, and the way to the game's own
-- from inside it: the whole of it, or one entry that comes straight back.
-- The entry of a new catch is ours too (NewEntry.lua).
local Native = {}

local function indexOf(list, value)
  for i, entry in ipairs(list) do if entry == value then return i end end
end

-- `Pokedex.show` opens ours when it is on.  Answers the game's own.
local function takeOver(Pokedex, enabled, open)
  local show = Pokedex.show
  function Pokedex.show(dex, opts)
    if not enabled() then return show(dex, opts) end
    return open(opts and opts.onClose)
  end
  return show
end

-- The same for the entry of a new catch, the function `name`.
-- `opened(species, opts)` opens ours and calls `opts.onDone` after it.
local function takeOverCatch(Pokedex, name, enabled, opened)
  local own = Pokedex[name]
  Pokedex[name] = function(species, opts)
    if not enabled() then return own(species, opts) end
    return opened(species, opts or {})
  end
end

-- The picture of the one caught, with its own colours, spots or letter.
local function pictureOf(engine, species, opts)
  local Pokemon, own = engine.Pokemon, opts.personality or 0
  return Pokemon.frontPic(Pokemon.picSpecies(species, own), nil, opts.shiny, own, "dex").image
end

local ROWS_ON_SCREEN = 9

-- FireRed and LeafGreen.  engine = { KantoDex, PokedexData, Runtime };
-- `newEntry(species, caught)` opens NewEntry.lua's.
-- Answers { original(), entry(species, national) }.
function Native.installKanto(engine, enabled, open, newEntry)
  local Pokedex, alone = engine.KantoDex, false
  local show = takeOver(Pokedex, enabled, open)
  -- The battle draws the Pokemon itself, coming out of the dark.
  takeOverCatch(Pokedex, "showRegistration", enabled, function(species, opts)
    newEntry(species, { done = function() if opts.onDone then opts.onDone() end end })
  end)
  local handle = Pokedex.handleInput
  function Pokedex.handleInput(input)
    handle(input)
    if alone and Pokedex.screen ~= "data" then
      alone = false
      Pokedex.close()
    end
  end
  local function session() return engine.Runtime.getSession() end
  local way = {}
  function way.original()
    alone = false
    show(session().dex, { session = session() })
  end
  function way.entry(species, national)
    show(session().dex, { session = session(), mode = national and "national" or "kanto" })
    local at = indexOf(engine.PokedexData.getOrderList(Pokedex.currentOrder, session().dex), species) or 1
    Pokedex.listCursor, Pokedex.cursor, Pokedex.listScroll = at, at, math.max(0, at - ROWS_ON_SCREEN)
    Pokedex.selectedSpecies, Pokedex.subScreenPrev = species, "ordered_list"
    Pokedex.page, Pokedex.screen, alone = "entry", "data", true
  end
  return way
end

-- The place of `species` in Hoenn's list, which counts from 0.
local function hoennPlace(Pokedex, s, species)
  for i = 0, s.list.count - 1 do
    local item = s.list.items[i]
    if item and Pokedex.speciesOf(item.dexNum) == species then return i end
  end
  return 0
end

-- `s.advDexOnly`: the species whose entry is all there is to see.
local function wrapTasks(Pokedex)
  local tasks = Pokedex.tasks
  local main, exit = tasks.openMain, tasks.exitInfo
  function tasks.openMain(s, ...)
    if not s.advDexOnly then return main(s, ...) end
    s.selected = hoennPlace(Pokedex, s, s.advDexOnly)
    s.info = { scrolling = false, monDone = false, bgLoaded = false, skipCry = false }
    s.fn, s.state = "loadInfo", 0
  end
  function tasks.exitInfo(s, ...)
    if not s.advDexOnly then return exit(s, ...) end
    if s.pal:fadeActive() then return end
    s.selected, s.dexMode, s.dexOrder = unpack(s.advDexKept, 1, 3)
    s.fn = "close"
  end
end

-- What the battle goes on with after a new catch's entry: the Pokemon in the
-- middle of the screen, as the game's own leaves it.
local function handBack(species, opts)
  return function(image)
    if not opts.onDone then return end
    opts.onDone({ sprite = { img = image, x = 120, y = 80, x2 = 0, y2 = 0, scaleY = 1 }, species = species,
      personality = opts.personality, otId = opts.otId, otSecretId = opts.otSecretId, shiny = opts.shiny })
  end
end

-- Ruby, Sapphire and Emerald.  engine = { HoennDex, Pokemon, Runtime };
-- `newEntry` as above.
function Native.installHoenn(engine, enabled, open, newEntry)
  local Pokedex = engine.HoennDex
  local show = takeOver(Pokedex, enabled, open)
  takeOverCatch(Pokedex, "showCaughtMon", enabled, function(species, opts)
    newEntry(species, { image = pictureOf(engine, species, opts), done = handBack(species, opts) })
  end)
  wrapTasks(Pokedex)
  local function session() return engine.Runtime.getSession() end
  local way = {}
  function way.original() show(session().dex, { session = session() }) end
  function way.entry(species, national)
    local s = show(session().dex, { session = session() })
    s.advDexKept = { s.selected, s.dexMode, s.dexOrder }
    s.advDexOnly, s.dexMode, s.dexOrder = species, national and 1 or 0, 0
  end
  return way
end

return Native
