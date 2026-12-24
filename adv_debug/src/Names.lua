-- The game's names, which are in capitals, as the menu writes them.
local Names = {}

-- What stays in capitals.
local CAPITALS = { HP = true, PP = true, TM = true, HM = true, S = true, X = true, SS = true }

-- "LITTLEROOT TOWN" as "Littleroot Town", "HP UP" as "HP Up".
function Names.title(name)
  return (tostring(name):gsub("%a[%a\128-\255']*", function(word)
    if CAPITALS[word] then return word end
    return word:sub(1, 1):upper() .. word:sub(2):lower()
  end))
end

return Names
