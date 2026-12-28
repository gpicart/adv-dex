-- Who gives the Pokedex's models in each region (src/dex/Models.lua): its
-- leaders, by the flags of their badges, and its professor.
--
-- A home answers what shared/Story.lua's env does and
--   region        its id
--   state()       nil in a game without it, or { badges, own }: how many the
--                 player has of every region, and how many of this one
--   badgeFlag(n)  the save's flag of its badge `n`
--   professor()   { name, map, localId }
-- Johto is read from no game, so A Tale Across the Sea says these of it.
local Homes = {}

Homes.BADGES = 8

local PROFESSORS = {
  hoenn = { map = "LITTLEROOT_TOWN_PROFESSOR_BIRCHS_LAB", localId = 2, name = "BIRCH" },
  kanto = { map = "OAKS_LAB", localId = 4, name = "OAK" },
}

local function counted(env, own) return { badges = env.state().badges, own = own } end

-- A region with a game's tables.
local function ofGame(Story, env, regions, id)
  local home, professor = Story.of(env, regions, id), PROFESSORS[id]
  local state = home.state
  function home.state()
    local own = state()
    return own and counted(env, own.badges)
  end
  function home.badgeFlag(n) return home.flagId(("FLAG_BADGE%02d_GET"):format(n)) end
  function home.professor()
    return { name = professor.name, map = home.mapId(professor.map), localId = professor.localId }
  end
  return home
end

-- One without: a version that does not say who gives there has nobody.
local function ofDrawn(env, regions, id)
  local home = setmetatable({ region = id }, { __index = env })
  local function row() return regions.drawnRow(id) end
  function home.state()
    local region = row()
    return region and region.professor and region.badgeFlag and counted(env, region.badges()) or nil
  end
  function home.badgeFlag(n) return row().badgeFlag(n) end
  function home.professor() return row().professor end
  return home
end

-- Every home by its region.  `env`: shared/Story.lua's of the whole game.
function Homes.new(Story, env, regions)
  local homes = { johto = ofDrawn(env, regions, "johto") }
  for id in pairs(PROFESSORS) do homes[id] = ofGame(Story, env, regions, id) end
  return homes
end

-- The one of the region the player is in.
function Homes.here(homes, regions)
  local johto = regions.drawnRow("johto")
  if johto and johto.here and johto.here() and homes.johto.state() then return homes.johto end
  return homes[regions.list()[1].id]
end

return Homes
