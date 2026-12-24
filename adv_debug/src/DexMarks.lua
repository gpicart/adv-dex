-- The Pokedex's seen and caught marks, by whole groups: none, the region's
-- or all 386.  What is caught is always seen too.
local DexMarks = {}
DexMarks.__index = DexMarks

DexMarks.GROUPS = { "none", "region", "all" }

-- `parts`: Dex, Pokemon and Runtime.
function DexMarks.new(parts) return setmetatable({ parts = parts }, DexMarks) end

-- The species' numbers of a group, by national number.
function DexMarks:species(group)
  local out, Dex = {}, self.parts.Dex
  if group == "none" then return out end
  local version = self.parts.Runtime.getSession().version
  for national = 1, Dex.NATIONAL_MAX do
    local species = self.parts.Pokemon.speciesFromNational(national)
    if species and (group == "all" or Dex.inRegional(species, version)) then out[#out + 1] = species end
  end
  return out
end

function DexMarks:count(caught)
  local Dex, dex = self.parts.Dex, self.parts.Runtime.getSession().dex
  local has, n = caught and Dex.isCaught or Dex.isSeen, 0
  for _, species in ipairs(self:species("all")) do
    if has(dex, species) then n = n + 1 end
  end
  return n
end

local function wipe(marks) for key in pairs(marks or {}) do marks[key] = nil end end

-- Leaves exactly that group seen, or caught: fewer seen are fewer caught,
-- and more caught are more seen.
function DexMarks:set(caught, group)
  local Dex, dex = self.parts.Dex, self.parts.Runtime.getSession().dex
  local list, kept = self:species(group), {}
  for _, species in ipairs(list) do
    if not caught and Dex.isCaught(dex, species) then kept[#kept + 1] = species end
  end
  wipe(dex.caught)
  wipe(dex.owned)
  if not caught then wipe(dex.seen) end
  for _, species in ipairs(list) do (caught and Dex.setCaught or Dex.setSeen)(dex, species) end
  for _, species in ipairs(kept) do Dex.setCaught(dex, species) end
end

return DexMarks
