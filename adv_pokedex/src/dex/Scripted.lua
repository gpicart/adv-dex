-- The Pokemon the game's scripts hand over or put in front of the player:
-- gifts, eggs and the ones that wait on the map.  Read from the scripts
-- themselves, so nothing is listed here.  Pure Lua.
local Scripted = {}

local KINDS = { givemon = "gift", giveegg = "egg", setwildbattle = "battle" }

local function push(list, value) if value then list[#list + 1] = value end end

-- The scripts a map starts with: its people, signs, steps and its own.
local function rootsOf(def)
  local keys = {}
  for _, list in ipairs({ def.objects or {}, def.bgEvents or {}, def.coordEvents or {} }) do
    for _, event in pairs(list) do push(keys, type(event) == "table" and event.scriptKey) end
  end
  local function walk(value)
    if type(value) == "string" then push(keys, value) end
    if type(value) == "table" then for _, inner in pairs(value) do walk(inner) end end
  end
  walk(def.mapScripts)
  return keys
end

-- Every operation reached from `keys`, once each.
local function eachOp(scripts, keys, fn)
  local seen, at = {}, 1
  while keys[at] do
    local script = scripts[keys[at]]
    if script and not seen[keys[at]] then
      seen[keys[at]] = true
      for _, op in ipairs(script) do
        fn(op)
        push(keys, op.target)
        push(keys, op.eventScript)
      end
    end
    at = at + 1
  end
end

-- By species: { { map, kind = "gift" | "egg" | "battle", level } ... }.
-- `maps`: the game's by id.  A species kept in a variable is left out.
function Scripted.scan(scripts, maps, isSpecies)
  local out = {}
  for id, def in pairs(maps) do
    local known = {}
    eachOp(scripts, rootsOf(def), function(op)
      local kind, species = KINDS[op.op], tonumber(op[1])
      if not kind or not species or not isSpecies(species) or known[species .. kind] then return end
      known[species .. kind] = true
      out[species] = out[species] or {}
      table.insert(out[species], { map = id, kind = kind, level = tonumber(op[2]) })
    end)
  end
  for _, list in pairs(out) do table.sort(list, function(a, b) return a.map < b.map end) end
  return out
end

return Scripted
