-- Every map the story stops on: its wild table still answers.
local Wild = { STEPS = 300 }

function Wild.stop(t)
  local Encounters = require("src.core.game3.encounters")
  local map = t.S.mapNow()
  local header = Encounters.tableFor(map)
  if not (header and header.land) then return end
  local met, bad = 0, 0
  for _ = 1, Wild.STEPS do
    local found = Encounters.rollSweetScent(map, "land")
    if found then
      met = met + 1
      local species, level = tonumber(found.species), tonumber(found.level)
      if not species or species < 1 or not level or level < 1 or level > 100 then bad = bad + 1 end
    end
  end
  t:check(met > 0 and bad == 0, ("%s: %d wild Pokemon met, %d wrong"):format(map, met, bad))
end

return Wild
