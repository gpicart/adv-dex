-- Birch's lab to the first badge.
local Steps = require("tools.story.hoenn.steps")
local S = require("tools.story.hoenn.helper")

local function route103(game)
  Steps.go(game, "LITTLEROOT_TOWN", "ROUTE101", "OLDALE_TOWN", "ROUTE103")
  Steps.talk(game, 2)
  return true
end

local function pokedex(game)
  Steps.go(game, "OLDALE_TOWN", "ROUTE101", "LITTLEROOT_TOWN", "LITTLEROOT_TOWN_PROFESSOR_BIRCHS_LAB")
  Steps.settle(game)
  if not S.flag("FLAG_SYS_POKEDEX_GET") then Steps.talk(game, 2) end
  Steps.flag("FLAG_SYS_POKEDEX_GET")
  return true
end

local function petalburg(game)
  Steps.go(game, "LITTLEROOT_TOWN", "ROUTE101", "OLDALE_TOWN", "ROUTE102", "PETALBURG_CITY", "PETALBURG_CITY_GYM")
  Steps.talk(game, 1)
  Steps.settle(game)
  Steps.var("VAR_PETALBURG_GYM_STATE", 2)
  return true
end

local function woods(game)
  Steps.go(game, "PETALBURG_CITY", "ROUTE104", "PETALBURG_WOODS", "ROUTE104", "RUSTBORO_CITY")
  return true
end

local function roxanne(game)
  Steps.go(game, "RUSTBORO_CITY_GYM")
  Steps.talk(game, 1)
  Steps.flag("FLAG_BADGE01_GET")
  return true
end

return {
  { id = "route103", run = route103 },
  { id = "pokedex", run = pokedex },
  { id = "petalburg", run = petalburg },
  { id = "woods", run = woods },
  { id = "roxanne", run = roxanne },
}
