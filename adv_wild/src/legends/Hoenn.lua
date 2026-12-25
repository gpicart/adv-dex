-- The legendaries Ruby, Sapphire and Emerald cannot give in one save, and
-- where each one stands (docs/dev/dex-plan.md, "Legendaries").
--
--   when      "badges" = with the eight badges, "league" = after it;
--   national  only with WILD on NATIONAL;
--   only      the games that get it.
local Hoenn = { ID = "hoenn" }

local RUBY, SAPPHIRE = { ruby = true }, { sapphire = true }
local NOT_EMERALD = { ruby = true, sapphire = true }

Hoenn.SPOTS = {
  { name = "JIRACHI", level = 30, map = "MOSSDEEP_CITY", x = 53, y = 7, when = "league" },
  { name = "KYOGRE", level = 45, map = "SEAFLOOR_CAVERN_ROOM9", x = 17, y = 42, when = "league", only = RUBY },
  { name = "GROUDON", level = 45, map = "SEAFLOOR_CAVERN_ROOM9", x = 17, y = 42, when = "league", only = SAPPHIRE },
  { name = "DEOXYS", level = 30, map = "METEOR_FALLS_B1F_1R", x = 17, y = 16, when = "league", only = NOT_EMERALD },
  { name = "ARTICUNO", level = 45, map = "SHOAL_CAVE_LOW_TIDE_ICE_ROOM", x = 15, y = 12, when = "badges",
    national = true },
  { name = "ZAPDOS", level = 45, map = "NEW_MAUVILLE_INSIDE", x = 35, y = 5, when = "badges", national = true },
  { name = "MOLTRES", level = 45, map = "FIERY_PATH", x = 20, y = 3, when = "badges", national = true },
  { name = "RAIKOU", level = 45, map = "ROUTE118", x = 52, y = 10, when = "badges", national = true },
  { name = "ENTEI", level = 45, map = "MT_CHIMNEY", x = 24, y = 14, when = "badges", national = true },
  { name = "SUICUNE", level = 45, map = "ROUTE120", x = 21, y = 72, when = "badges", national = true },
  { name = "MEWTWO", level = 70, map = "VICTORY_ROAD_B2F", x = 5, y = 7, when = "league", national = true },
  { name = "CELEBI", level = 30, map = "PETALBURG_WOODS", x = 42, y = 9, when = "league", national = true },
  { name = "MEW", level = 30, map = "ROUTE119", x = 12, y = 56, when = "league", national = true, only = NOT_EMERALD },
  { name = "LUGIA", level = 70, map = "SHOAL_CAVE_LOW_TIDE_INNER_ROOM", x = 21, y = 10, when = "league",
    national = true, only = NOT_EMERALD },
  { name = "HO_OH", level = 70, map = "MT_PYRE_SUMMIT", x = 24, y = 8, when = "league",
    national = true, only = NOT_EMERALD },
}

-- Who hands over the ferry's tickets after the League: a sailor (the
-- picture's number is the same in the three games) in the harbour.
Hoenn.TICKET_GIVER = { map = "LILYCOVE_CITY_HARBOR", x = 13, y = 11, graphicsId = 49 }

local EON = { item = 275, name = "EON TICKET", place = "SOUTHERN ISLAND" }
local function eon(flag) return setmetatable({ flag = flag }, { __index = EON }) end

-- `flag` is what lets the ferry sail there.  With Kanto in the same game its
-- sailor has the MYSTIC TICKET (`alone`), and MEW (`species`) is left to it.
Hoenn.TICKETS = {
  emerald = {
    eon("FLAG_ENABLE_SHIP_SOUTHERN_ISLAND"),
    { item = 371, name = "AURORA TICKET", place = "BIRTH ISLAND", flag = "FLAG_ENABLE_SHIP_BIRTH_ISLAND" },
    { item = 370, name = "MYSTIC TICKET", place = "NAVEL ROCK", flag = "FLAG_ENABLE_SHIP_NAVEL_ROCK",
      national = true, alone = true },
    { item = 376, name = "OLD SEA MAP", place = "FARAWAY ISLAND", flag = "FLAG_ENABLE_SHIP_FARAWAY_ISLAND",
      national = true, species = "MEW" },
  },
  ruby = { eon("FLAG_SYS_HAS_EON_TICKET") },
  sapphire = { eon("FLAG_SYS_HAS_EON_TICKET") },
}

-- The flags by which the islands remember that theirs is gone for good
-- without a catch.  Ruby and Sapphire use one flag (206) for both ways, so
-- there it also takes that `species` was never caught.
Hoenn.GONE = {
  emerald = {
    { flag = "FLAG_DEFEATED_LATIAS_OR_LATIOS" }, { flag = "FLAG_DEFEATED_DEOXYS" }, { flag = "FLAG_DEFEATED_MEW" },
    { flag = "FLAG_DEFEATED_LUGIA" }, { flag = "FLAG_DEFEATED_HO_OH" },
  },
  ruby = { { flag = 206, species = "LATIAS" } },
  sapphire = { { flag = 206, species = "LATIOS" } },
}

return Hoenn
