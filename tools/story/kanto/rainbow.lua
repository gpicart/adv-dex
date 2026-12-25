-- Vermilion City to the fourth badge, through Rock Tunnel and the Rocket
-- Hideout under Celadon's Game Corner.
local Steps = require("tools.story.kanto.steps")

local function rockTunnel(game)
  Steps.clear(game, 7)
  Steps.go(game, "ROUTE_6", "UNDERGROUND_PATH_SOUTH_ENTRANCE", "UNDERGROUND_PATH_NORTH_SOUTH_TUNNEL",
    "UNDERGROUND_PATH_NORTH_ENTRANCE", "ROUTE_5", "CERULEAN_CITY")
  Steps.cross(game, 47, 19, "right", "ROUTE_9")
  Steps.clear(game, 10)
  Steps.go(game, "ROUTE_10", "ROCK_TUNNEL_1F#1", "ROCK_TUNNEL_B1F#1", "ROCK_TUNNEL_1F#3", "ROCK_TUNNEL_B1F#3",
    "ROCK_TUNNEL_1F#5", "ROUTE_10#2", "LAVENDER_TOWN")
  return true
end

local function celadon(game)
  Steps.go(game, "ROUTE_8", "UNDERGROUND_PATH_EAST_ENTRANCE", "UNDERGROUND_PATH_EAST_WEST_TUNNEL",
    "UNDERGROUND_PATH_WEST_ENTRANCE", "ROUTE_7", "CELADON_CITY", "CELADON_CITY_CONDOMINIUMS_1F")
  Steps.talk(game, 4)
  Steps.item("ITEM_TEA")
  return true
end

local function hideout(game)
  Steps.go(game, "CELADON_CITY", "CELADON_CITY_GAME_CORNER")
  Steps.talk(game, 11)
  Steps.press(game, 11, 1)
  Steps.go(game, "ROCKET_HIDEOUT_B1F", "ROCKET_HIDEOUT_B2F#2", "ROCKET_HIDEOUT_B3F", "ROCKET_HIDEOUT_B4F")
  Steps.talk(game, 3)
  Steps.talk(game, 4)
  Steps.item("ITEM_LIFT_KEY")
  return true
end

local function giovanni(game)
  Steps.go(game, "ROCKET_HIDEOUT_B3F", "ROCKET_HIDEOUT_B2F")
  -- What lies there is in the way to the lift.
  Steps.pick(game, 2, 5)
  Steps.go(game, "ROCKET_HIDEOUT_ELEVATOR")
  Steps.lift(game, 0, 2, "B4F", "ROCKET_HIDEOUT_B4F")
  Steps.talk(game, 5)
  Steps.talk(game, 6)
  Steps.talk(game, 1)
  Steps.beat("TRAINER_BOSS_GIOVANNI")
  Steps.talk(game, 2)
  Steps.item("ITEM_SILPH_SCOPE")
  return true
end

local function erika(game)
  Steps.go(game, "ROCKET_HIDEOUT_ELEVATOR")
  Steps.lift(game, 0, 2, "B2F", "ROCKET_HIDEOUT_B2F")
  Steps.go(game, "ROCKET_HIDEOUT_B1F", "CELADON_CITY_GAME_CORNER", "CELADON_CITY")
  Steps.clear(game, 11)
  Steps.go(game, "CELADON_CITY_GYM")
  Steps.clear(game, 9)
  Steps.talk(game, 7)
  Steps.flag("FLAG_BADGE04_GET")
  Steps.beat("TRAINER_LEADER_ERIKA")
  -- Out while the tree is down: it is back when the game is opened again.
  Steps.go(game, "CELADON_CITY")
  return true
end

return {
  { id = "rock_tunnel", run = rockTunnel },
  { id = "celadon", run = celadon },
  { id = "rocket_hideout", run = hideout },
  { id = "silph_scope", run = giovanni },
  { id = "erika", run = erika },
}
