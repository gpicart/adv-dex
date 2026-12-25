-- Everything the bot gets that the story did not give goes to the report.
local Gifts = {}

local function describe(name, args)
  local out = {}
  for i = 1, args.n do
    local value = args[i]
    if type(value) == "table" then value = value[1] and table.concat(value, ", ") or value.name end
    if value ~= nil then out[#out + 1] = tostring(value) end
  end
  return name .. " " .. table.concat(out, " ")
end

local WATCHED = { "giveMon", "giveItem", "setMoves", "setLevel", "setFlag", "setVar" }

function Gifts.watch(S, report)
  for _, name in ipairs(WATCHED) do
    local original = S[name]
    S[name] = function(...)
      report:gave(describe(name, { n = select("#", ...), ... }))
      return original(...)
    end
  end
end

return Gifts
