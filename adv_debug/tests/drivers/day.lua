-- Driver: the debug menu's Advance Day page in the real game
-- (tools/driver.sh, with adv_day's folder from its own repository):
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_debug/tests/drivers/day.lua <adv_day>
--
-- With the pad: every part of the day, the hour and the minute, and REAL,
-- read back from the mod.  Screenshots go to SHOT_DIR.  Prints PASS/FAIL
-- lines and quits with the count.
return function(game)
  local D = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_debug/tests/drivers/lib.lua")(game)
  local HOENN = D.version ~= "firered" and D.version ~= "leafgreen"

  local function setNumber(label, want)
    D.choose(label)
    for _ = 1, 60 do
      if D.menu:top().rows[1].value == tostring(want) then break end
      D.press("up")
    end
    D.press("a")
  end

  D.run(function()
    D.boot()
    local day = assert(game.mods.exports.adv_day, "adv_day is not installed")
    D.openMenu()
    D.choose("Advance Day")
    D.press("select")
    for part, hour in pairs({ Morning = 4, Day = 10, Evening = 18, Night = 20 }) do
      D.choose("Go to " .. part)
      D.equal(day.hour(), hour, part)
      D.equal(day.part(), part:lower(), "its part")
    end
    setNumber("Hour", 23)
    setNumber("Minute", 30)
    D.check(day.hour() == 23 and day.minute() == 30, "half past eleven at night")
    D.shot("day-tests")
    if HOENN then
      D.press("b")
      D.choose("Clock")
      D.equal(D.value("Eevee, by friendship"), "Umbreon, by Advance Day", "the Clock page")
      D.shot("day-clock")
      D.press("b")
      D.choose("Advance Day")
    end
    day.setOption("dayLength", "real")
    local before = day.hour()
    D.choose("Go to " .. (before >= 10 and before < 18 and "Night" or "Day"))
    D.equal(day.hour(), before, "REAL: the hour stays")
    D.shot("day-real")
  end)
end
