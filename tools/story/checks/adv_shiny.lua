-- SHINY ODDS over many wild battles that do not start.
local Shiny = { EXPECTED = 16, MOST = 16000 }

local function count(t, tries)
  local Bridge, Pokemon = require("src.core.game3.battle_bridge"), require("src.core.game3.pokemon")
  local session, start, shiny = t.S.session(), Bridge.start, 0
  Bridge.start = function(_, _, wild)
    local mon = { personality = wild.personality or 1, otId = session.trainerId,
      otSecretId = Pokemon.playerSecretId(session) }
    if Pokemon.isShiny(mon) then shiny = shiny + 1 end
    return true
  end
  local mod = require("src.core.game3.runtime")._mod
  for _ = 1, tries do Bridge.startWild(mod, t.game, { species = 25, level = 5 }, {}) end
  Bridge.start = start
  return shiny
end

function Shiny.visit(t, own, badges)
  if badges ~= 1 then return end
  local odds = own.option("shinyOdds") == "game" and 8192 or tonumber(own.option("shinyOdds"))
  local tries = math.min(Shiny.MOST, Shiny.EXPECTED * odds)
  local due, seen = tries / odds, count(t, tries)
  -- Four deviations of a count that rare, either way.
  local slack = 4 * math.sqrt(due) + 1
  t:check(math.abs(seen - due) <= slack, ("%d shiny in %d, 1 in %d asked"):format(seen, tries, odds))
end

return Shiny
