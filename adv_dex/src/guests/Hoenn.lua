-- The guests of Ruby, Sapphire and Emerald's maps in REGION: what lives on
-- the same map in one of the three versions and not in all of them.
--
-- One line per area: "SPECIES share lowest-highest level".  The share is the
-- species' own on that map, and only weighs it against the other guests
-- there.  src/Guests.lua leaves out the ones the player's game already has on
-- the map, so one table serves the three.
local Hoenn = {}

Hoenn.MAPS = {
  SOOTOPOLIS_CITY = {
    old = "TENTACOOL 30 5-10",
  },
  ROUTE102 = {
    land = "LOTAD 20 3-4, SEEDOT 20 3-4, SURSKIT 1 3-3",
    water = "GOLDEEN 1 20-30, SURSKIT 1 20-30",
  },
  ROUTE104 = {
    land = "ZIGZAGOON 50 4-5, POOCHYENA 40 4-5, MARILL 20 4-5",
  },
  ROUTE110 = {
    land = "POOCHYENA 20 12-12, ZIGZAGOON 20 12-12",
  },
  ROUTE111 = {
    water = "GOLDEEN 1 20-30, SURSKIT 1 20-30",
  },
  ROUTE112 = {
    land = "MACHOP 25 14-16, MARILL 25 14-16",
  },
  ROUTE113 = {
    land = "SANDSHREW 25 14-16, SLUGMA 25 14-16",
  },
  ROUTE114 = {
    land = "LOTAD 30 15-16, SEEDOT 30 15-16, LOMBRE 20 16-18, SEVIPER 19 15-17, ZANGOOSE 19 15-17, "
      .. "NUZLEAF 10 15-18, SURSKIT 1 15-15",
    water = "GOLDEEN 1 20-30, SURSKIT 1 20-30",
  },
  ROUTE116 = {
    land = "POOCHYENA 28 6-8, ZIGZAGOON 28 6-8, ABRA 10 7-7",
  },
  ROUTE117 = {
    land = "POOCHYENA 30 13-14, ZIGZAGOON 30 13-14, ROSELIA 30 13-14, SEEDOT 1 13-13, SURSKIT 1 13-13",
    water = "GOLDEEN 1 20-30, SURSKIT 1 20-30",
  },
  ROUTE120 = {
    land = "MIGHTYENA 30 25-27, LINOONE 30 25-27, POOCHYENA 20 25-25, ZIGZAGOON 20 25-25, SEEDOT 1 25-25, "
      .. "SURSKIT 1 25-25",
    water = "GOLDEEN 1 20-30, SURSKIT 1 20-30",
  },
  ROUTE121 = {
    land = "DUSKULL 30 26-28, SHUPPET 30 26-28, POOCHYENA 20 26-26, MIGHTYENA 20 26-28, "
      .. "ZIGZAGOON 20 26-26, LINOONE 20 26-28",
  },
  ROUTE123 = {
    land = "DUSKULL 30 26-28, SHUPPET 30 26-28, POOCHYENA 20 26-26, MIGHTYENA 20 26-28, "
      .. "ZIGZAGOON 20 26-26, LINOONE 20 26-28",
  },
  METEOR_FALLS_1F_1R = {
    land = "LUNATONE 20 14-18, SOLROCK 20 14-18",
    water = "LUNATONE 10 5-35, SOLROCK 10 5-35",
  },
  METEOR_FALLS_1F_2R = {
    land = "LUNATONE 35 33-39, SOLROCK 35 33-39",
    water = "LUNATONE 10 5-35, SOLROCK 10 5-35",
  },
  METEOR_FALLS_B1F_1R = {
    land = "LUNATONE 35 33-39, SOLROCK 35 33-39",
    water = "LUNATONE 10 5-35, SOLROCK 10 5-35",
  },
  METEOR_FALLS_B1F_2R = {
    land = "LUNATONE 25 35-39, SOLROCK 25 35-39",
    water = "LUNATONE 10 5-35, SOLROCK 10 5-35",
  },
  GRANITE_CAVE_B1F = {
    land = "SABLEYE 10 9-11, MAWILE 10 9-11",
  },
  GRANITE_CAVE_B2F = {
    land = "SABLEYE 20 10-12, MAWILE 20 10-12",
  },
  PETALBURG_WOODS = {
    land = "POOCHYENA 30 5-6, ZIGZAGOON 30 5-6",
  },
  MT_PYRE_1F = {
    land = "DUSKULL 100 22-29, SHUPPET 100 22-29",
  },
  MT_PYRE_2F = {
    land = "DUSKULL 100 22-29, SHUPPET 100 22-29",
  },
  MT_PYRE_3F = {
    land = "DUSKULL 100 22-29, SHUPPET 100 22-29",
  },
  MT_PYRE_EXTERIOR = {
    land = "SHUPPET 60 27-29, DUSKULL 40 27-29, MEDITITE 30 27-29",
  },
  CAVE_OF_ORIGIN_1F = {
    land = "SABLEYE 30 30-34, MAWILE 30 30-34",
  },
  CAVE_OF_ORIGIN_B1F = {
    land = "SABLEYE 30 30-34, MAWILE 30 30-34",
  },
  CAVE_OF_ORIGIN_B2F = {
    land = "SABLEYE 30 30-34, MAWILE 30 30-34",
  },
  CAVE_OF_ORIGIN_B3F = {
    land = "SABLEYE 30 30-34, MAWILE 30 30-34",
  },
  VICTORY_ROAD_B1F = {
    land = "MEDICHAM 10 40-40, MAWILE 5 38-38, MEDITITE 5 38-38",
  },
  VICTORY_ROAD_B2F = {
    land = "SABLEYE 35 40-44, MAWILE 35 40-44, MEDICHAM 15 40-44",
  },
  SKY_PILLAR_1F = {
    land = "SABLEYE 30 33-50, MAWILE 30 48-50, DUSCLOPS 15 48-50, BANETTE 15 37-50",
  },
  SKY_PILLAR_3F = {
    land = "SABLEYE 30 33-53, MAWILE 30 51-53, DUSCLOPS 15 51-53, BANETTE 15 37-53",
  },
  SKY_PILLAR_5F = {
    land = "SABLEYE 30 33-56, MAWILE 30 54-56, DUSCLOPS 15 54-56, BANETTE 15 37-56",
  },
}

-- Ruby and Sapphire's Safari Zone has no second half: what Emerald keeps
-- there, and in Artisan Cave, comes to the four areas they do have.  Emerald
-- itself is left out (`only`).
Hoenn.EXTRA = {
  only = { ruby = true, sapphire = true },
  MAPS = {
    SAFARI_ZONE_NORTHWEST = {
      land = "TEDDIURSA 30 27-29, SUNKERN 20 27-29, LEDYBA 10 27-27, HOUNDOUR 10 28-29, MILTANK 10 28-29",
      super = "REMORAID 60 25-35, OCTILLERY 5 35-40",
    },
    SAFARI_ZONE_NORTHEAST = {
      land = "AIPOM 30 27-29, PINECO 15 27-29, HOOTHOOT 15 27-29, GLIGAR 10 28-29",
      rocks = "SHUCKLE 100 20-30",
    },
    SAFARI_ZONE_SOUTHWEST = {
      land = "MAREEP 30 25-27, SPINARAK 20 25-27, SNUBBULL 10 25-27, SMEARGLE 10 25-27",
      water = "WOOPER 95 20-30, QUAGSIRE 5 30-35",
    },
    SAFARI_ZONE_SOUTHEAST = {
      land = "MAREEP 30 25-27, STANTLER 15 25-27, SPINARAK 15 25-27, SMEARGLE 10 25-27",
    },
  },
}

-- The starters and the desert's fossils, for whichever the player did not
-- choose: each takes one 10% slot of the map's guest table.
Hoenn.CHOICES = {
  ROUTE111 = { land = "LILEEP 10 20-21, ANORITH 10 20-21" },
  ROUTE117 = { land = "TORCHIC 10 14-15" },
  ROUTE118 = { land = "MUDKIP 10 24-26" },
  ROUTE119 = { land = "TREECKO 10 25-26" },
}

return Hoenn
