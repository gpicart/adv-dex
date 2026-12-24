-- Heal party: HP, PP and status, as a Pokemon Center does.
local Heal = {}

Heal.ORDER = 90

function Heal.install(menu, parts, touch)
  local function party() return parts.Runtime.getSession().party or {} end
  menu:add({ order = Heal.ORDER, label = "Heal party",
    value = function() return #party() .. " Pokemon" end,
    action = function(list)
      if #party() == 0 then return list:say("No Pokemon to heal", "red") end
      touch()
      parts.Party.healAll(party())
      list:say("Party healed")
    end })
end

return Heal
