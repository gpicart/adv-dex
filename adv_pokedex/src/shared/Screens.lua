-- What the mods' own screens ask the engine for: the brush, how much of a
-- Pokemon the player knows, sounds and layers.
local Screens = {}

Screens.PARTS = {
  Audio = "core.game3.audio",
  Dex = "core.game3.dex",
  Font = "ui.game3.frlg_font",
  Pokemon = "core.game3.pokemon",
  Profile = "core.game3.profile",
  Runtime = "core.game3.runtime",
  Sounds = "core.game3.se_ids",
  Stack = "ui.game3.stack",
}

-- `parts`: the engine's modules, by the names above; `Paint`: src/shared/Paint.lua.
function Screens.new(parts, Paint)
  local env = { Pokemon = parts.Pokemon, close = parts.Stack.pop }
  env.ui = Paint.new(parts.Font, parts.Pokemon, function()
    local id = parts.Profile.active().id
    return id == "ruby" or id == "sapphire"
  end)
  function env.state(species)
    local dex = parts.Runtime.getSession().dex
    return parts.Dex.isCaught(dex, species) and "caught" or parts.Dex.isSeen(dex, species) and "seen" or "unseen"
  end
  function env.sound(name) parts.Audio.playSe(parts.Sounds.resolve(name)) end
  function env.open(layer, screen)
    parts.Stack.push(layer, screen, { hideBelow = true, fullscreen = true })
  end
  return env
end

return Screens
