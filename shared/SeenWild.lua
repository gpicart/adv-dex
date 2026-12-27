-- Wild Pokemon that are seen on the map before their battle.
--
-- Vivid Worlds (wilds_of_hoenn, by poooooby) draws each wild Pokemon when it
-- appears, and the battle comes later, with the same personality.  A shiny
-- roll made in the battle would come too late: the one on the map would look
-- like any other.  So theirs is made when they appear, through the filter
-- Vivid Worlds offers, and not again in the battle.
local SeenWild = {}

local VIVID_WORLDS = "wilds_of_hoenn"

-- `roll(encounter)` is called once for each one that appears; `id` names it
-- among Vivid Worlds' filters.  Answers `rolled(opts)`: whether the wild
-- battle that starts with `opts` is with one of those.
function SeenWild.install(mod, id, roll)
  local added = false
  mod.events:on("game.ready", function()
    local other = mod.find(VIVID_WORLDS)
    local add = other and other.exports and other.exports.addSpawnFilter
    added = add ~= nil and add(id, function(encounter)
      roll(encounter)
      return encounter
    end) == true
  end)
  return function(opts) return added and opts ~= nil and opts.wildsOfHoenn == true end
end

return SeenWild
