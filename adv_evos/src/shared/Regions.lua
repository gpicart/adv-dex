-- The regions of the running game.  "A Tale Across the Sea" puts Kanto inside
-- Emerald and says of each what other mods need (its `exports.regions()`);
-- any other game is one region, its own.
--
-- A region, as that mod writes them (its src/RegionRows.lua):
--   id             "hoenn" or "kanto"
--   game, family   whose tables it plays by: "emerald" and "rse"
--   owns(mapId)    whether a map is of the region
--   flag(name)     a flag's number in the save, by its name in that game
--   sprite(id)     a picture's number, by the one it has in that game
--   badges(), league()   what the player has won there
local Regions = {}

Regions.PARTS = {
  Flags = "core.game3.scripting.flags",
  Pokemon = "core.game3.pokemon",
  Profile = "core.game3.profile",
  Space = "core.game3.scripting.space",
}

-- The National numbers that live in the other region, where the player of a
-- joined game can go for them.
local ACROSS = { hoenn = { 1, 151 }, kanto = { 252, 386 } }
-- And those of Johto's own story, which waits for them there once it is open:
-- CELEBI comes to ILEX FOREST with the GS BALL.
local IN_JOHTO = { [251] = true }

-- The running game as its only region.
local function ownRow(parts)
  local Flags, profile = parts.Flags, parts.Profile.active()
  local row = { id = profile.family == "rse" and "hoenn" or "kanto", game = profile.id, family = profile.family }
  function row.owns() return true end
  function row.flag(name) return tonumber(name) or Flags.active().IDS[name] end
  function row.sprite(id) return id end
  function row.badges() return Flags.countBadges(parts.Space.getStore()) end
  function row.league() return Flags.getFlag(parts.Space.getStore(), nil, row.flag("FLAG_SYS_GAME_CLEAR")) end
  return row
end

-- `parts`: the engine's modules, by the names above.  `find()` answers the
-- exports of "A Tale Across the Sea", or nil.  Everything is asked at the
-- moment: that mod can load after this one.
function Regions.new(parts, find)
  local regions = {}

  -- Every region, the player's first.
  function regions.list()
    local sea = find()
    return sea and sea.regions and sea.regions() or { ownRow(parts) }
  end

  -- Whether the game has more than one.
  function regions.joined() return #regions.list() > 1 end

  -- The region by its id, nil when the running game has not got it.
  function regions.get(id)
    for _, row in ipairs(regions.list()) do if row.id == id then return row end end
  end

  -- The region of a map.
  function regions.of(mapId)
    for _, row in ipairs(regions.list()) do if row.owns(mapId) then return row end end
  end

  -- The region of a map when another mod added it to the running game.
  function regions.added(mapId)
    local region = regions.joined() and regions.of(mapId)
    return region and region.game ~= parts.Profile.active().id and region or nil
  end

  -- What is said of a region that is read from no game, nil while it is
  -- closed: Johto, which list() leaves out because it has no game's tables to
  -- play by.
  function regions.drawnRow(id)
    local sea = find()
    for _, row in ipairs(sea and sea.drawnRegions and sea.drawnRegions() or {}) do
      if row.id == id then return row end
    end
  end
  function regions.drawn(id) return regions.drawnRow(id) ~= nil end

  -- Whether a species, by its name, is left to another region: it lives
  -- there, and the player of `id` can sail to it.
  function regions.across(id, name)
    local range = ACROSS[id]
    if not (range and regions.joined()) then return false end
    local species = parts.Pokemon.speciesFromName(name)
    local number = species and parts.Pokemon.national(species) or 0
    if IN_JOHTO[number] and regions.drawn("johto") then return true end
    return number >= range[1] and number <= range[2]
  end
  return regions
end

-- For `mod`, with its shared/Engine.lua; nil when the engine lacks a module.
function Regions.forMod(mod, Engine)
  local parts = Engine.parts(Regions.PARTS)
  return parts and Regions.new(parts, function()
    local sea = mod.find("adv_across_the_sea")
    return sea and sea.exports
  end)
end

return Regions
