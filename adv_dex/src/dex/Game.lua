-- What the new Pokedex asks the engine for: main.lua hands the engine's
-- modules (`parts`) and what other steps of the mod know (`own`).
local Game = {}

local SPECIES = 411
local FIELDS = { "land", "water", "rocks", "fishing" }

-- The Hoenn games write the entry's text as they draw it.
local function hoennText(parts, species)
  local dexView = { descriptionPage = 0 }
  local items = parts.HoennDex.monInfo(dexView, parts.Pokemon.national(species), true, true, false)
  return items[#items].text
end

-- Every map with wild Pokemon, its place and its ways, WILD's guests in.
local function eachMap(own, fn)
  local Ways, Guests = own.m["nav.Ways"], own.m.Guests
  for id, def in pairs(own.maps()) do
    local header = own.wildTable(id)
    local wild = false
    for _, field in ipairs(FIELDS) do wild = wild or (header and header[field] ~= nil) end
    if wild then
      local guests = header.mapNum and own.guests(header) or nil
      local land = Ways.landOf(tonumber(def.mapType))
      fn(own.placeName(id, def), Ways.of(header, guests, Guests.AREAS, own.m.Wild.GUEST_ODDS, land, own.mark(id)))
    end
  end
end

local function whereEnv(parts, own, game)
  local env = { game = game, legends = own.legends, species = parts.Pokemon.speciesFromName }
  function env.eachMap(fn) eachMap(own, fn) end
  function env.placeOf(map)
    local id = own.maps()[map] and map or own.mapId(map)
    return own.placeName(id, own.maps()[id])
  end
  function env.scripted()
    local bundle = parts.Space.bundle
    return own.m["dex.Scripted"].scan(bundle and bundle.scripts or {}, own.maps(), function(species)
      return species >= 1 and species <= SPECIES
    end)
  end
  return env
end

local function newFamily(parts, own, game)
  local Pokemon = parts.Pokemon
  local env = { last = SPECIES, evolutions = Pokemon.evolutions, species = Pokemon.speciesFromName,
    eggOf = parts.Breeding.eggSpecies }
  function env.rules()
    local evos = own.evos()
    return { kanto = game().family ~= "rse", tradeEvos = evos ~= nil and evos.option("tradeEvos") == "on",
      level = evos and evos.LEVEL, item = function(id) return parts.Items.info(id).name end }
  end
  return own.m["dex.Family"].new(env)
end

-- `own`: m, option(key), evos() (Advance Evolutions' exports, or nil), maps(), wildTable(id),
-- guests(header), legends(), mapId(name), placeName(id, def), mark(id) (HourTables.marker),
-- byHour() (whether the hour counts), ui, national(), news(), and state(species),
-- sound(name), open and close as the DexNav has them.
function Game.new(parts, own)
  local env = { Pokemon = parts.Pokemon, ui = own.ui, state = own.state, sound = own.sound, open = own.open,
    close = own.close }
  local index, indexOf
  function env.game()
    local profile = parts.Profile.active()
    return { id = profile.id, family = profile.family, wild = own.option("wild") }
  end
  env.family = newFamily(parts, own, env.game)
  function env.where(species)
    local of = own.option("wild") .. (own.byHour() and " by the hour" or "")
    if indexOf ~= of then index, indexOf = own.m["dex.Where"].index(whereEnv(parts, own, env.game)), of end
    return own.m["dex.Where"].rows(index, species, env.family, parts.Pokemon.name)
  end
  -- Where most of them live, for a photo: land, cave, floor or water.
  local scenes, scenesOf = {}, nil
  function env.scene(species)
    local wild = own.option("wild")
    if scenesOf ~= wild then scenes, scenesOf = {}, wild end
    scenes[species] = scenes[species] or own.m["dex.Notebook"].sceneOf(env.where(species))
    return scenes[species]
  end
  function env.style() return own.option("dexStyle") end
  env.news = own.news
  function env.text(species)
    if env.game().family == "rse" then return hoennText(parts, species) end
    return parts.PokedexData.getEntry(parts.Pokemon.national(species)).description
  end
  -- The region's Pokedex, and the National one once the save has it.
  function env.dexes()
    local dexes = { { name = env.game().family == "rse" and "HOENN" or "KANTO", species = {} } }
    if own.national() then dexes[2] = { name = "NATIONAL", species = {} } end
    for number = 1, 386 do
      local species = parts.Pokemon.speciesFromNational(number)
      local regional = parts.Dex.regionalNumber(species)
      if regional then dexes[1].species[regional] = species end
      if dexes[2] then dexes[2].species[number] = species end
    end
    return dexes
  end
  -- adv_moves brings the Fairy type.
  function env.hasFairy()
    local clefairy = parts.Pokemon.types(35)
    return clefairy[1] == 18 or clefairy[2] == 18
  end
  local last = {}
  function env.remember(species, dex) last.species, last.dex = species, dex end
  function env.recall() return last.species, last.dex end
  function env.cry(species) parts.Audio.playCry(species) end
  return env
end

return Game
