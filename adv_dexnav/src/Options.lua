-- This mod's options (docs/dev/dex-plan.md, "Options"): the rows
-- src/shared/Settings.lua and src/shared/OptionsPage.lua read.
local OFF_ON = { { "off", "OFF" }, { "on", "ON" } }

return {
  { key = "dexnav", label = "DEXNAV", place = 5, default = "on", values = OFF_ON },
  { key = "dexnavCall", label = "DEXNAV CALL", place = 6, default = "on", values = OFF_ON },
  { key = "dexnavChain", label = "DEXNAV CHAIN", place = 7, default = "on", values = OFF_ON },
}
