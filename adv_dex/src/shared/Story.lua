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

-- `parts`: the engine's modules, by the names above.
function Story.new(parts)
  local env, Space, Flags, Profile = {}, parts.Space, parts.Flags, parts.Profile
  function env.bundle() return Space.bundle end
  -- One Island's maps have a prefix of their own.
  function env.mapId(name)
    return name:find("^SEVII_") and name or (PREFIX[Profile.active().id] or "") .. name
  end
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

return Story
