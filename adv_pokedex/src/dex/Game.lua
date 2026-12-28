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

-- The ways of a map, WILD's guests in, with whoever comes at any hour.
local function waysOf(own, id, header, land)
  local Ways, lists = own.m["shared.Ways"], own.mapHours.of(id)
  local function ways(wild, mark)
    return Ways.of(wild, own.wild.guests(wild), own.m["shared.Areas"], own.wild.guestOdds(), land, mark)
  end
  if lists then return own.m["shared.MapHours"].whole(lists, ways) end
  return ways(header, own.wild.marker(id))
end

-- Every map with wild Pokemon, its place and its ways.
local function eachMap(own, fn)
  for id, def in pairs(own.maps()) do
    local header = own.wildTable(id)
    local wild = false
    for _, field in ipairs(FIELDS) do wild = wild or (header and header[field] ~= nil) end
    if wild then
      local land = own.m["shared.Ways"].landOf(tonumber(def.mapType))
      fn(own.placeName(id, def), waysOf(own, id, header, land), own.shelf:regionOf(id))
    end
  end
end

local function whereEnv(parts, own, game)
  local env = { game = game, legends = own.wild.legends, species = parts.Pokemon.speciesFromName }
  function env.eachMap(fn) eachMap(own, fn) end
  function env.placeOf(map)
    local id = own.maps()[map] and map or own.mapId(map)
    return own.placeName(id, own.maps()[id]), own.shelf:regionOf(id)
  end
  function env.regions() return own.shelf:all() end
  function env.scripted()
    local bundle = parts.Space.bundle
    return own.m["dex.Scripted"].scan(bundle and bundle.scripts or {}, own.maps(), function(species)
      return species >= 1 and species <= SPECIES
    end)
  end
  return env
end

-- The game's own regional Pokedex, as a book of Books.lua.
local function ownBook(parts, game)
  local family = game().family
  return { id = "own", name = family == "rse" and "HOENN" or "KANTO", game = game().id, family = family,
    numberOf = parts.Dex.regionalNumber, owns = function() return true end }
end

-- Every regional Pokedex, and the National one once the save has it: each
-- { name, book, species = { ... } } by its numbers.
local function dexes(parts, own)
  local out = {}
  for i, book in ipairs(own.shelf:list()) do out[i] = { name = book.name, book = book, species = {} } end
  local national = own.national() and { name = #out > 1 and "NAT'L" or "NATIONAL", national = true, species = {} }
  for number = 1, 386 do
    local species = parts.Pokemon.speciesFromNational(number)
    for _, dex in ipairs(out) do
      local regional = dex.book.numberOf(species)
      if regional then dex.species[regional] = species end
    end
    if national then national.species[number] = species end
  end
  if national then out[#out + 1] = national end
  return out
end

-- How the game compares a Pokemon with the player: { mon, player, picture,
-- name }, the first two its scales.
local function compare(parts, species)
  local session, national = parts.Runtime.getSession(), parts.Pokemon.national(species)
  local isGirl = session.gender == 1 or session.gender == "female" or session.gender == "girl"
  local profile, out = parts.Profile.active(), { name = session.name or "" }
  local entry
  if profile.family == "rse" then
    parts.entries = parts.entries or parts.Mapsec.readLua("pokemon/pokedex/entries.lua") or {}
    entry = parts.entries[parts.HoennDex.speciesOf(national)] or {}
    local id = parts.Constants.of(profile.id):id("trainer_classes", "TRAINER_PIC_" .. (isGirl and "MAY" or "BRENDAN"))
    out.picture = parts.Kit.rgbaImage(("data/generated/gba/trainers/front/%d.rgba"):format(id), 64, 64)
  else
    entry = parts.PokedexData.getEntry(national)
    out.picture = parts.KantoChrome.getTrainerPic(isGirl and "female" or "male")
  end
  out.mon, out.player = entry.pokemonScale, entry.trainerScale
  return out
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

-- `own`: m, option(key), evos() (Advance Evolutions' exports, or nil),
-- lineMoves() (Advance Movesets' function, or nil), wild (WildLink's), maps(),
-- books(all) (Books.lua's `foreign`), pages() (Atlas.lua's), wildTable(id),
-- mapId(name), placeName(id, def), national(), news(), and screens
-- (src/shared/Screens.lua), which it completes.
function Game.new(parts, own)
  local env = own.screens
  local index, indexOf
  function env.game()
    local profile = parts.Profile.active()
    return { id = profile.id, family = profile.family, wild = own.wild.mode() }
  end
  own.shelf = own.m["dex.Books"].new(own.books, function() return ownBook(parts, env.game) end)
  env.family, env.shelf = newFamily(parts, own, env.game), own.shelf
  function env.where(species)
    local of = own.wild.mode() .. (own.wild.hour() and " by the hour" or "")
    if indexOf ~= of then index, indexOf = own.m["dex.Where"].index(whereEnv(parts, own, env.game)), of end
    return own.m["dex.Where"].rows(index, species, env.family, parts.Pokemon.name)
  end
  -- Where most of them live, for a photo: land, cave, floor or water.
  local scenes, scenesOf = {}, nil
  function env.scene(species)
    local wild = own.wild.mode()
    if scenesOf ~= wild then scenes, scenesOf = {}, wild end
    scenes[species] = scenes[species] or own.m["dex.Notebook"].sceneOf(env.where(species))
    return scenes[species]
  end
  -- What its Pokemon learn by level: Advance Movesets adds the moves of its
  -- pre-evolutions, which Pokemon.learnset does not have.
  function env.learnset(species) return (own.lineMoves() or parts.Pokemon.learnset)(species) end
  function env.style() return own.option("dexStyle") end
  env.news = own.news
  function env.size(species)
    local entry = parts.Pokemon.dexEntry(species)
    return entry.height, entry.weight
  end
  function env.text(species)
    if env.game().family == "rse" then return hoennText(parts, species) end
    return parts.PokedexData.getEntry(parts.Pokemon.national(species)).description
  end
  function env.compare(species) return compare(parts, species) end
  -- The regions with their own Pokemon, the player's first; none in a game with one.
  function env.regions()
    local out, books = {}, own.shelf:all()
    for i, book in ipairs(#books > 1 and books or {}) do out[i] = book.id end
    return out
  end
  function env.atlas()
    return own.m["dex.Atlas"].new(parts, own.pages, #env.regions() > 0 and "hoenn" or nil)
  end
  function env.dexes() return dexes(parts, own) end
  -- Advance Fairy brings the Fairy type.
  function env.hasFairy()
    local clefairy = parts.Pokemon.types(35)
    return clefairy[1] == 18 or clefairy[2] == 18
  end
  -- The last one seen and in which dex, while the player is in that region.
  local last = {}
  function env.remember(species, dex) last = { species = species, dex = dex, home = own.shelf:list()[1].name } end
  function env.recall()
    if last.home == own.shelf:list()[1].name then return last.species, last.dex end
  end
  function env.input() return parts.Runtime._game.input end
  function env.cry(species) parts.Audio.playCry(species) end
  return env
end

return Game
