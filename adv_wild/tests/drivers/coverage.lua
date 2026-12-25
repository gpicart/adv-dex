-- The species one save can get, for the drivers: what is wild, what a script
-- gives, and what evolves and hatches from those.
local Coverage = {}

local GIVES = { givemon = true, giveegg = true, setwildbattle = true }

-- Altering Cave's other tables only come with an event of the time.
local function eachSlot(node, found)
  if type(node) ~= "table" then return end
  if type(node.species) == "number" and node.minLevel then found[node.species] = true; return end
  for key, child in pairs(node) do
    if key ~= "variants" then eachSlot(child, found) end
  end
end

local function scripted(Pokemon, found)
  for _, rows in pairs(require("src.core.game3.scripting.space").ensureBundle().scripts) do
    for _, row in ipairs(type(rows) == "table" and rows or {}) do
      local species = type(row) == "table" and GIVES[row.op] and tonumber(row.species or row[1])
      if species and Pokemon.keyName(species) then found[species] = true end
    end
  end
end

-- Everything one save meets or is given, before evolving and breeding.
-- `exports`: Advance Wild's; `given`: the names of those a script gives in a
-- way this cannot read.
function Coverage.sources(exports, given)
  local Pokemon, found = require("src.core.game3.pokemon"), {}
  eachSlot(require("src.core.game3.encounters")._tables, found)
  eachSlot(exports.guests(), found)
  for name in given:gmatch("%S+") do found[Pokemon.speciesFromName(name)] = true end
  for _, spot in ipairs(exports.legends()) do found[Pokemon.speciesFromName(spot.name)] = true end
  scripted(Pokemon, found)
  return found
end

-- Evolutions (TRADE EVOS on) and breeding, until nothing new comes out.
function Coverage.closure(found)
  local Pokemon, near = require("src.core.game3.pokemon"), {}
  for species = 1, 411 do near[species] = {} end
  for species = 1, 411 do
    for _, row in ipairs(Pokemon.evolutions(species)) do
      if near[row.target] then
        table.insert(near[species], row.target)
        table.insert(near[row.target], species)
      end
    end
  end
  local open = {}
  for species in pairs(found) do open[#open + 1] = species end
  while #open > 0 do
    for _, other in ipairs(near[table.remove(open)] or {}) do
      if not found[other] then found[other], open[#open + 1] = true, other end
    end
  end
  return found
end

return Coverage
