-- What the people and the Pokemon a mod puts on the map ask the engine for:
-- the running game's scripts, flags, maps and progress.
local Story = {}

Story.PARTS = {
  Flags = "core.game3.scripting.flags",
  Pokemon = "core.game3.pokemon",
  Profile = "core.game3.profile",
  Runtime = "core.game3.runtime",
  Space = "core.game3.scripting.space",
  TextIR = "core.game3.scripting.text_ir",
}

local PREFIX = { emerald = "EM_", ruby = "RU_", sapphire = "SA_", firered = "FR_", leafgreen = "FR_" }

-- One Island's maps have a prefix of their own.
local function mapId(game, name)
  return name:find("^SEVII_") and name or (PREFIX[game] or "") .. name
end

-- `parts`: the engine's modules, by the names above.
function Story.new(parts)
  local env, Space, Flags, Profile = {}, parts.Space, parts.Flags, parts.Profile
  function env.bundle() return Space.bundle end
  function env.mapId(name) return mapId(Profile.active().id, name) end
  function env.session() return parts.Runtime.getSession() end
  env.species = function(name) return parts.Pokemon.speciesFromName(name) end
  function env.flagId(flag) return tonumber(flag) or Flags.active().IDS[flag] end
  function env.getFlag(id) return Flags.getFlag(Space.getStore(), nil, id) end
  function env.clearFlag(id) Flags.setFlag(Space.getStore(), nil, id, false) end
  function env.toText(ascii) return parts.TextIR.fromAscii(ascii) end
  function env.state()
    return { game = Profile.active().id, family = Profile.active().family,
      badges = Flags.countBadges(Space.getStore()), league = env.getFlag(env.flagId("FLAG_SYS_GAME_CLEAR")) }
  end
  return env
end

-- `env` for one region (shared/Regions.lua): its maps, its flags and what the
-- player has won there.  state() is nil in a game without that region, and
-- nothing else is to be asked then.
function Story.of(env, regions, id)
  local own = setmetatable({ region = id }, { __index = env })
  local function row() return regions.get(id) end
  function own.mapId(name) return mapId(row().game, name) end
  function own.flagId(flag) return row().flag(flag) end
  function own.sprite(picture) return row().sprite(picture) end
  function own.across(name) return regions.across(id, name) end
  function own.joined() return regions.joined() end
  function own.state()
    local region = row()
    return region and { game = region.game, family = region.family, badges = region.badges(), league = region.league() }
  end
  return own
end

return Story
