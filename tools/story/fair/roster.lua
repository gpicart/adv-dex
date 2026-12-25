-- The fair team, by region: a common pick, each from the badge at which a
-- player can have it and as it is caught there.  It joins at the level of the
-- team's lowest.  `machines` are the HMs it is taught once the story gives
-- them.  The starter is the opening's.  Hoenn's are five: Emerald's tests
-- look for the gift Castform in the party.
local ROCK_SMASH, STRENGTH = "ROCK_SMASH", "STRENGTH"
local HOENN = {
  starter = { species = "TORCHIC", machines = { ROCK_SMASH, STRENGTH } },
  { species = "TAILLOW", badges = 0, machines = { "FLY" } },
  { species = "RALTS", badges = 0 },
  { species = "MARILL", badges = 1, machines = { "SURF", "DIVE", "WATERFALL" } },
  { species = "ELECTRIKE", badges = 2, machines = { "FLASH" } },
}
local KANTO = {
  starter = { species = "CHARMANDER", machines = { "CUT" } },
  { species = "PIDGEY", badges = 0, machines = { "FLY" } },
  { species = "MANKEY", badges = 0 },
  { species = "ABRA", badges = 2 },
  { species = "MAGIKARP", badges = 2, machines = { "SURF", STRENGTH, "WATERFALL" } },
  { species = "JOLTEON", badges = 4 },
}

local MACHINES = { CUT = "ITEM_HM01", FLY = "ITEM_HM02", SURF = "ITEM_HM03", STRENGTH = "ITEM_HM04",
  FLASH = "ITEM_HM05", ROCK_SMASH = "ITEM_HM06", WATERFALL = "ITEM_HM07", DIVE = "ITEM_HM08" }

-- Lie away from the bot's way; it is given them at these badges, before the
-- road to the League needs them.
local AWAY = { FLASH = 8, WATERFALL = 8 }

return { MACHINES = MACHINES, AWAY = AWAY,
  emerald = HOENN, ruby = HOENN, sapphire = HOENN, firered = KANTO, leafgreen = KANTO }
