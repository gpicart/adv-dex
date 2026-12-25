-- SHINY ODDS: the row src/shared/Settings.lua and src/shared/OptionsPage.lua
-- read.

-- GAME, 1/4096, 1/2048 ... 1/2, ALWAYS: stored as "game", "4096" ... "2",
-- "1" (the one in how many).
local function values()
  local out = { { "game", "GAME" } }
  local n = 4096
  while n >= 2 do
    out[#out + 1] = { tostring(n), "1/" .. n }
    n = n / 2
  end
  out[#out + 1] = { "1", "ALWAYS" }
  return out
end

return { { key = "shinyOdds", label = "SHINY ODDS", place = 4, default = "512", values = values() } }
