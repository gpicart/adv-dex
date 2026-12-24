-- What NATIONAL adds to Ruby, Sapphire and Emerald's maps, on top of REGION's
-- guests (src/guests/Hoenn.lua, same lines): the species of the other
-- regions, by habitat and at the map's levels.
local Hoenn = {}

local SWIMMERS = "POLIWAG 2 20-30"

Hoenn.MAPS = {
  -- Before the first badge.
  ROUTE101 = { land = "PIDGEY 30 2-3, RATTATA 30 2-3, SENTRET 30 2-3" },
  ROUTE102 = { land = "NIDORAN_F 20 3-4, NIDORAN_M 20 3-4", water = SWIMMERS },
  ROUTE103 = { land = "SPEAROW 40 2-4, MEOWTH 25 3-4, MANKEY 25 3-4" },
  ROUTE104 = { land = "HOPPIP 30 4-5, BELLSPROUT 20 4-5", good = "KRABBY 100 10-30" },
  PETALBURG_WOODS = { land = "CATERPIE 30 5-6, WEEDLE 30 5-6, PARAS 20 5-6, VENONAT 20 5-6" },

  -- First to third badge.
  ROUTE116 = { land = "EKANS 20 6-8, EEVEE 5 7-8" },
  RUSTURF_TUNNEL = { land = "DIGLETT 40 5-8, DUNSPARCE 20 6-8, CLEFAIRY 20 6-8" },
  GRANITE_CAVE_1F = { land = "DIGLETT 40 6-10, PARAS 30 7-10, ONIX 20 8-10" },
  GRANITE_CAVE_B1F = { land = "ONIX 10 9-11, CUBONE 10 9-11" },
  GRANITE_CAVE_B2F = { land = "ONIX 20 10-12, CUBONE 20 10-12" },
  ROUTE106 = { good = "KRABBY 60 10-30, QWILFISH 20 10-30", super = "QWILFISH 100 25-35" },
  ROUTE110 = { land = "DROWZEE 20 12-13, GROWLITHE 20 12-13", water = "SLOWPOKE 100 15-30" },
  ROUTE117 = { land = "BELLSPROUT 20 13-14, YANMA 10 13-14", water = SWIMMERS },

  -- Third and fourth badge.
  ROUTE111 = { land = "EKANS 30 19-21, CUBONE 30 19-22", water = SWIMMERS },
  ROUTE112 = { land = "PONYTA 20 14-16, MANKEY 20 14-16, TYROGUE 10 14-16" },
  FIERY_PATH = { land = "GROWLITHE 30 14-16, CUBONE 20 14-16, MAGBY 15 14-16" },
  ROUTE113 = { land = "FARFETCHD 20 14-16, CUBONE 20 14-16" },
  ROUTE114 = { water = SWIMMERS },
  METEOR_FALLS_1F_1R = { land = "CLEFAIRY 20 14-18, TOGEPI 10 14-16" },
  JAGGED_PASS = { land = "PONYTA 30 20-22, MANKEY 30 20-22, MAGBY 15 20-22" },

  -- Fifth and sixth badge.
  ROUTE115 = { land = "FARFETCHD 20 23-26, TYROGUE 20 23-26, MR_MIME 15 23-26, CHANSEY 5 24-26" },
  NEW_MAUVILLE_ENTRANCE = { land = "ELEKID 40 22-26, PORYGON 20 22-26, DITTO 20 22-26" },
  NEW_MAUVILLE_INSIDE = { land = "ELEKID 40 22-26, PORYGON 20 22-26, DITTO 20 22-26" },
  ROUTE118 = { land = "MEOWTH 30 24-26, DROWZEE 30 24-25, ELEKID 10 24-26" },
  ROUTE119 = { land = "EXEGGCUTE 30 24-27, TANGELA 25 24-27, YANMA 20 24-27, SCYTHER 10 25-27" },
  ROUTE120 = { land = "VENONAT 20 25-27, LICKITUNG 20 25-27, SUDOWOODO 15 25-27", water = SWIMMERS },
  ROUTE121 = { land = "MURKROW 30 26-28, GASTLY 20 24-26" },
  ROUTE123 = { land = "MURKROW 30 26-28, MISDREAVUS 20 26-28" },
  MT_PYRE_1F = { land = "GASTLY 100 22-24" },
  MT_PYRE_2F = { land = "GASTLY 100 22-24" },
  MT_PYRE_3F = { land = "HAUNTER 60 25-29, MISDREAVUS 60 25-29" },
  MT_PYRE_EXTERIOR = { land = "MURKROW 40 27-29, MISDREAVUS 30 27-29" },
  SAFARI_ZONE_NORTHWEST = {
    land = "SCYTHER 15 27-29, LICKITUNG 15 27-29, TANGELA 15 27-29, SNORLAX 5 29-31",
  },
  SAFARI_ZONE_SOUTHWEST = {
    land = "TAUROS 15 25-29, KANGASKHAN 15 25-29, EXEGGCUTE 15 25-27, CHANSEY 10 25-29",
  },

  -- Seventh and eighth badge.
  ROUTE124 = { super = "SHELLDER 100 25-40" },
  ROUTE125 = { water = "SEEL 100 25-33", super = "SHELLDER 100 25-40" },
  ROUTE129 = { water = "MANTINE 100 25-35" },
  ROUTE131 = { water = "MANTINE 80 25-35, LAPRAS 20 30-35" },
  ROUTE132 = { super = "QWILFISH 100 25-40" },
  SHOAL_CAVE_LOW_TIDE_ENTRANCE_ROOM = {
    land = "SEEL 40 26-32, SWINUB 30 26-32", water = "SEEL 80 25-33, LAPRAS 20 30-35",
  },
  SHOAL_CAVE_LOW_TIDE_INNER_ROOM = { land = "SWINUB 40 26-32, SEEL 30 26-32, DELIBIRD 20 26-32" },
  SHOAL_CAVE_LOW_TIDE_LOWER_ROOM = { land = "SWINUB 40 26-32, SMOOCHUM 20 26-29" },
  SHOAL_CAVE_LOW_TIDE_ICE_ROOM = { land = "SWINUB 40 26-32, SNEASEL 30 26-32, DELIBIRD 20 26-32, JYNX 10 30-32" },
  SEAFLOOR_CAVERN_ROOM6 = { water = "SLOWPOKE 100 25-35" },
  CAVE_OF_ORIGIN_ENTRANCE = { land = "UNOWN 100 28-34" },
  METEOR_FALLS_1F_2R = { land = "CLEFAIRY 35 33-38, LARVITAR 15 25-29" },
  METEOR_FALLS_B1F_2R = { land = "LARVITAR 15 25-29", super = "DRATINI 80 25-29, DRAGONAIR 20 35-45" },
  VICTORY_ROAD_1F = { land = "ONIX 40 36-40, MAROWAK 30 36-40, DITTO 20 36-40, PUPITAR 10 36-40" },
  VICTORY_ROAD_B1F = { land = "ONIX 10 38-42, PUPITAR 5 38-42" },
}

-- Fixed slots, as REGION's: the other regions' starters and fossils, and the
-- rare ones that would take the whole quarter if they were a map's only guest.
Hoenn.CHOICES = {
  ROUTE117 = { land = "BULBASAUR 10 13-14" },
  FIERY_PATH = { land = "CHARMANDER 10 14-16" },
  ROUTE114 = { land = "SQUIRTLE 10 15-16" },
  JAGGED_PASS = { land = "CYNDAQUIL 10 20-22" },
  ROUTE118 = { land = "TOTODILE 10 24-26", good = "OMANYTE 20 20-30" },
  ROUTE119 = { land = "CHIKORITA 10 24-26", good = "KABUTO 20 20-30" },
  ROUTE111 = { land = "AERODACTYL 5 20-22" },
  SAFARI_ZONE_NORTHWEST = { super = "DRATINI 15 25-35" },
  SAFARI_ZONE_SOUTHWEST = { super = "DRATINI 15 25-35" },
  ROUTE133 = { water = "LAPRAS 30 30-35" },
}

return Hoenn
