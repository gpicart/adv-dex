-- The options that are still this mod's (docs/dev/dex-plan.md, "Options"):
-- the rows src/shared/Settings.lua and src/shared/OptionsPage.lua read.
-- Places 3 and 4 are Advance Evolutions' and Advance Shiny's.
local OFF_ON = { { "off", "OFF" }, { "on", "ON" } }

return {
  { key = "wild", label = "WILD", place = 1, default = "region",
    values = { { "game", "GAME" }, { "region", "REGION" }, { "national", "NATIONAL" } } },
  { key = "timeOfDay", label = "TIME OF DAY", place = 2, default = "on", values = OFF_ON },
  { key = "dexnav", label = "DEXNAV", place = 5, default = "on", values = OFF_ON },
  { key = "dexnavCall", label = "DEXNAV CALL", place = 6, default = "on", values = OFF_ON },
  { key = "dexnavChain", label = "DEXNAV CHAIN", place = 7, default = "on", values = OFF_ON },
  { key = "dexStyle", label = "DEX STYLE", place = 8, default = "device",
    values = { { "game", "GAME" }, { "device", "DEVICE" }, { "notebook", "NOTEBOOK" }, { "dark", "DARK" } } },
}
