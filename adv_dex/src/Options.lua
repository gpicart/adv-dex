-- The options that are still this mod's (docs/dev/dex-plan.md, "Options"):
-- the rows src/shared/Settings.lua and src/shared/OptionsPage.lua read.
-- Places 1 to 4 are Advance Wild's, Advance Evolutions' and Advance Shiny's.
local OFF_ON = { { "off", "OFF" }, { "on", "ON" } }

return {
  { key = "dexnav", label = "DEXNAV", place = 5, default = "on", values = OFF_ON },
  { key = "dexnavCall", label = "DEXNAV CALL", place = 6, default = "on", values = OFF_ON },
  { key = "dexnavChain", label = "DEXNAV CHAIN", place = 7, default = "on", values = OFF_ON },
  { key = "dexStyle", label = "DEX STYLE", place = 8, default = "device",
    values = { { "game", "GAME" }, { "device", "DEVICE" }, { "notebook", "NOTEBOOK" }, { "dark", "DARK" } } },
}
