-- The new Pokedex opens and counts what the game has caught.
local Pokedex = {}

local function top() return require("src.ui.game3.stack").top() end

-- Those of the list the Pokedex shows that the game says are caught.
local function caughtOf(t, list)
  local Dex, n = require("src.core.game3.dex"), 0
  for _, species in ipairs(list) do
    if Dex.isCaught(t.S.session().dex, species) then n = n + 1 end
  end
  return n
end

function Pokedex.stop(t, own)
  if not t.S.flag("FLAG_SYS_POKEDEX_GET") or own.option("dexStyle") == "game" then return end
  local session = t.S.session()
  require("src.ui.game3.screens").get("pokedex", session).show(session.dex, { session = session })
  t.U.wait(8)
  local layer = top()
  if not t:check(layer and layer.id == "adv_pokedex", "the Pokedex opens") then return end
  local roster = layer.mod.roster
  local due = caughtOf(t, roster.list)
  t:check(roster.caught == due, ("%d caught in the Pokedex, %d in the game"):format(roster.caught, due))
  t:pressUntil("b", function() return top() == nil end)
end

return Pokedex
