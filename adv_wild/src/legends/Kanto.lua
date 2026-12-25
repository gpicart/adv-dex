-- The legendaries FireRed and LeafGreen cannot give in one save, and where
-- each one stands (docs/dev/dex-plan.md, "Legendaries").  The fields are
-- src/legends/Hoenn.lua's; Raikou, Entei and Suicune roam (src/Beasts.lua).
local Kanto = { ID = "kanto" }

Kanto.SPOTS = {
  { name = "MEW", level = 30, map = "POKEMON_MANSION_B1F", x = 31, y = 4, when = "league" },
  { name = "REGIROCK", level = 45, map = "ROCK_TUNNEL_B1F", x = 7, y = 13, when = "badges", national = true },
  { name = "REGICE", level = 45, map = "SEAFOAM_ISLANDS_B3F", x = 8, y = 4, when = "badges", national = true },
  { name = "REGISTEEL", level = 45, map = "POWER_PLANT", x = 35, y = 16, when = "badges", national = true },
  { name = "LATIAS", level = 45, map = "SEVII_ONE_ISLAND_TREASURE_BEACH", x = 9, y = 20, when = "badges",
    national = true },
  { name = "LATIOS", level = 45, map = "TWO_ISLAND_CAPE_BRINK", x = 8, y = 14, when = "badges", national = true },
  { name = "CELEBI", level = 30, map = "VIRIDIAN_FOREST", x = 12, y = 30, when = "league", national = true },
  { name = "JIRACHI", level = 30, map = "MT_MOON_B2F", x = 11, y = 4, when = "league", national = true },
  { name = "GROUDON", level = 45, map = "MT_EMBER_RUBY_PATH_B5F", x = 7, y = 4, when = "league", national = true },
  { name = "KYOGRE", level = 45, map = "SIX_ISLAND_DOTTED_HOLE_SAPPHIRE_ROOM", x = 7, y = 4, when = "league",
    national = true },
  { name = "RAYQUAZA", level = 70, map = "SEVEN_ISLAND_SEVAULT_CANYON", x = 6, y = 27, when = "league",
    national = true },
}

-- A sailor on Vermilion's pier.
Kanto.TICKET_GIVER = { map = "VERMILION_CITY", x = 22, y = 28, graphicsId = 62 }

-- The ferry here also asks for the pass that opens the last islands.
Kanto.AFTER = "Show the %s with a\\nRAINBOW PASS at the ferry, and\\lyou'll sail to %s!"

local TICKETS = {
  { item = 370, name = "MYSTIC TICKET", place = "NAVEL ROCK", flag = "FLAG_ENABLE_SHIP_NAVEL_ROCK", national = true },
  { item = 371, name = "AURORA TICKET", place = "BIRTH ISLAND", flag = "FLAG_ENABLE_SHIP_BIRTH_ISLAND",
    national = true, species = "DEOXYS" },
}
Kanto.TICKETS = { firered = TICKETS, leafgreen = TICKETS }

-- One that fainted; a catch sets another flag.
local GONE = {
  { flag = "FLAG_LUGIA_FLEW_AWAY" }, { flag = "FLAG_HO_OH_FLEW_AWAY" }, { flag = "FLAG_DEOXYS_FLEW_AWAY" },
}
Kanto.GONE = { firered = GONE, leafgreen = GONE }

return Kanto
