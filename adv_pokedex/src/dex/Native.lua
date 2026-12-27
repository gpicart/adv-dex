-- The new Pokedex in the place of the game's.  The entry of a new catch is
-- ours too (NewEntry.lua).
local Native = {}

-- `Pokedex.show` opens ours when it is on.
local function takeOver(Pokedex, enabled, open)
  local show = Pokedex.show
  function Pokedex.show(dex, opts)
    if not enabled() then return show(dex, opts) end
    return open(opts and opts.onClose)
  end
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

-- FireRed and LeafGreen.  engine = { KantoDex };
-- `newEntry(species, caught)` opens NewEntry.lua's.
function Native.installKanto(engine, enabled, open, newEntry)
  takeOver(engine.KantoDex, enabled, open)
  -- The battle draws the Pokemon itself, coming out of the dark.
  takeOverCatch(engine.KantoDex, "showRegistration", enabled, function(species, opts)
    newEntry(species, { done = function() if opts.onDone then opts.onDone() end end })
  end)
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

-- Ruby, Sapphire and Emerald.  engine = { HoennDex, Pokemon }; `newEntry` as
-- above.
function Native.installHoenn(engine, enabled, open, newEntry)
  takeOver(engine.HoennDex, enabled, open)
  takeOverCatch(engine.HoennDex, "showCaughtMon", enabled, function(species, opts)
    newEntry(species, { image = pictureOf(engine, species, opts), done = handBack(species, opts) })
  end)
end

return Native
