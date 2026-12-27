-- The WHERE tab's data: how to get each Pokemon in this save, wild or not.
-- Pure Lua over what main.lua hands it.
--
-- A row is { icon, name, and either `levels` and `share` (wild) or `note`;
-- `guest` when WILD put it there }.  Icons are Marks.SOURCES' keys or the
-- DexNav's ways.
local Where = {}

local HOENN, KANTO, JOHTO = "rse", "frlg", "johto"
local STONE_ISLE = "WITH THE %s"
local NOTES = { gift = "GIFT", egg = "EGG, A GIFT", battle = "WAITS THERE" }
local WHEN = { badges = "WITH 8 BADGES", league = "AFTER THE LEAGUE" }

-- What no table or script of the game names.  `wild`: the least WILD value
-- that gives it; `only`: the games that do.
local EM, RU, SA = { emerald = true }, { ruby = true }, { sapphire = true }
Where.EXTRAS = {
  [HOENN] = {
    { names = "TREECKO TORCHIC MUDKIP", icon = "gift", place = "ROUTE 101", note = "FIRST PARTNER" },
    { names = "FEEBAS", icon = "old", place = "ROUTE 119", note = "ROD, ON ITS 6 TILES" },
    { names = "LATIAS LATIOS", icon = "land", place = "ALL OVER HOENN", note = "ONE ROAMS, LV 40", only = EM },
    { names = "LATIOS", icon = "land", place = "ALL OVER HOENN", note = "ROAMS, LV 40", only = RU },
    { names = "LATIAS", icon = "land", place = "ALL OVER HOENN", note = "ROAMS, LV 40", only = SA },
    { names = "LATIAS LATIOS", icon = "ticket", place = "SOUTHERN ISLAND", ticket = "EON TICKET", only = EM,
      wild = "region" },
    { names = "DEOXYS", icon = "ticket", place = "BIRTH ISLAND", ticket = "AURORA TICKET", only = EM,
      wild = "region" },
    { names = "LUGIA HO_OH", icon = "ticket", place = "NAVEL ROCK", ticket = "MYSTIC TICKET", only = EM,
      wild = "national" },
    { names = "MEW", icon = "ticket", place = "FARAWAY ISLAND", ticket = "OLD SEA MAP", only = EM,
      wild = "national" },
  },
  [KANTO] = {
    { names = "BULBASAUR CHARMANDER SQUIRTLE", icon = "gift", place = "PALLET TOWN", note = "FIRST PARTNER" },
    { names = "HITMONLEE HITMONCHAN", icon = "gift", place = "SAFFRON CITY", note = "DOJO, ONE OF TWO" },
    { names = "MR_MIME", icon = "trade", place = "ROUTE 2", note = "SWAP IN A HOUSE" },
    { names = "JYNX", icon = "trade", place = "CERULEAN CITY", note = "SWAP IN A HOUSE" },
    { names = "FARFETCHD", icon = "trade", place = "VERMILION CITY", note = "SWAP IN A HOUSE" },
    { names = "LICKITUNG", icon = "trade", place = "ROUTE 18", note = "SWAP AT THE GATE" },
    { names = "PORYGON", icon = "prize", place = "CELADON CITY", note = "GAME CORNER PRIZE" },
    { names = "RAIKOU ENTEI SUICUNE", icon = "land", place = "ALL OVER KANTO", note = "ROAMS, LV 50" },
    { names = "LUGIA HO_OH", icon = "ticket", place = "NAVEL ROCK", ticket = "MYSTIC TICKET", wild = "national" },
    { names = "DEOXYS", icon = "ticket", place = "BIRTH ISLAND", ticket = "AURORA TICKET", wild = "national" },
  },
  [JOHTO] = {
    { names = "CHIKORITA CYNDAQUIL TOTODILE", icon = "gift", place = "NEW BARK TOWN", note = "FIRST PARTNER" },
    { names = "RAIKOU ENTEI", icon = "land", place = "ALL OVER JOHTO", note = "ROAMS, LV 40" },
    { names = "MACHOP", icon = "trade", place = "GOLDENROD CITY", note = "SWAP IN THE STORE" },
    { names = "ONIX", icon = "trade", place = "VIOLET CITY", note = "SWAP IN A HOUSE" },
    { names = "VOLTORB", icon = "trade", place = "OLIVINE CITY", note = "SWAP IN A HOUSE" },
    { names = "DODRIO", icon = "trade", place = "BLACKTHORN CITY", note = "SWAP IN A HOUSE" },
  },
}

-- With several regions, the ones of each: Johto plays by Hoenn's rules, but
-- has its own.
local EXTRAS_OF = { hoenn = HOENN, kanto = KANTO, johto = JOHTO }

local RANK = { game = 0, region = 1, national = 2 }

local function add(index, species, row)
  if not species then return end
  index[species] = index[species] or {}
  table.insert(index[species], row)
end

-- One place's way, from however many of its maps have it.
local function mergeWild(byKey, index, place, way, row)
  local key = row.species .. place.name .. (place.region or "") .. way.key
  local own = byKey[key]
  if not own then
    own = { icon = way.key, name = place.name, region = place.region, min = row.min, max = row.max, share = 0 }
    byKey[key] = own
    add(index, row.species, own)
  end
  own.min, own.max = math.min(own.min, row.min), math.max(own.max, row.max)
  for _, hour in ipairs({ "day", "night" }) do
    local share = row[hour] or (own[hour] and row.share)
    if share then own[hour] = math.max(own[hour] or own.share, share) end
  end
  own.side = own.side or row.side
  own.share, own.guest = math.max(own.share, row.share), own.guest or row.guest
end

-- A place's share at the hour that Pokemon comes out more, or all day.
function Where.best(row) return row.side and row[row.side] or row.share end

local function byShare(a, b)
  local first, second = Where.best(a), Where.best(b)
  if math.abs(first - second) > 1e-6 then return first > second end
  if a.name ~= b.name then return a.name < b.name end
  return a.icon < b.icon
end

-- `each(fn)` calls fn(place, ways, region) for every map with wild Pokemon.
local function addWild(index, each)
  local byKey = {}
  each(function(name, ways, region)
    local place = { name = name, region = region }
    for _, way in ipairs(ways) do
      for _, row in ipairs(way.rows) do mergeWild(byKey, index, place, way, row) end
    end
  end)
  for _, rows in pairs(index) do table.sort(rows, byShare) end
end

local function withLevel(level, text) return level and ("LV %d, %s"):format(level, text) or text end

local function addLegends(index, env)
  for _, spot in ipairs(env.legends()) do
    local place, region = env.placeOf(spot.map)
    add(index, env.species(spot.name), { icon = "battle", name = place, region = region, guest = true,
      note = withLevel(spot.level, WHEN[spot.when]) })
  end
end

-- Two scripts of one place are one row.
local function addScripted(index, env)
  for species, list in pairs(env.scripted()) do
    local seen = {}
    for _, source in ipairs(list) do
      local place, region = env.placeOf(source.map)
      local key = place .. (region or "")
      if not seen[key] then
        seen[key] = true
        add(index, species, { icon = source.kind, name = place, region = region,
          note = withLevel(source.level, NOTES[source.kind]) })
      end
    end
  end
end

-- `region` is nil when the game has only one.
local function addExtras(index, env, book, region)
  local own = book.family
  if region then own = EXTRAS_OF[region] end
  for _, extra in ipairs(Where.EXTRAS[own] or {}) do
    local due = (not extra.only or extra.only[book.game]) and RANK[env.game().wild] >= RANK[extra.wild or "game"]
    for name in (due and extra.names or ""):gmatch("%S+") do
      add(index, env.species(name), { icon = extra.icon, name = extra.place, region = region,
        guest = extra.wild ~= nil,
        note = extra.note or STONE_ISLE:format(extra.ticket) })
    end
  end
end

-- Every species' rows by species, the likeliest wild ones first.
--   env.eachMap(fn)     fn(place, ways, region) for every map with wild Pokemon;
--   env.legends()       the legendaries' spots;
--   env.scripted()      Scripted.scan's answer;
--   env.placeOf(map)    a map's place and region, by its name or id;
--   env.regions()       the regions, each { id, game, family } (Books.lua);
--   env.species(name)   a species by its name;
--   env.game()          { id, family, wild }.
function Where.index(env)
  local index = {}
  addWild(index, env.eachMap)
  addScripted(index, env)
  addLegends(index, env)
  local regions = env.regions()
  for _, book in ipairs(regions) do addExtras(index, env, book, #regions > 1 and book.id or nil) end
  return index
end

-- The rows of one species, with who it evolves from; the egg only when
-- there is nothing else.
--   family.from(species)     { from, how } or nil;
--   family.parent(species)   whose eggs give it, { name, note } or nil.
function Where.rows(index, species, family, nameOf)
  local rows = {}
  for _, row in ipairs(index[species] or {}) do rows[#rows + 1] = row end
  local from = family.from(species)
  if from then rows[#rows + 1] = { icon = "evolve", name = "EVOLVE " .. nameOf(from.from), note = from.how } end
  if #rows > 0 then return rows end
  local parent = family.parent(species)
  if parent then rows[1] = { icon = "egg", name = "EGG OF " .. nameOf(parent.species), note = parent.note } end
  return rows
end

return Where
