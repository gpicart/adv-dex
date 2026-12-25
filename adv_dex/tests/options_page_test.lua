-- The ADVANCE DEX page against the engine's own OPTIONS row table
-- (.upstream/src/ui/game3/option_rows.lua): run from the repository's root
-- with luajit adv_dex/tests/options_page_test.lua.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local Settings = require("adv_dex.src.Settings")
local OptionsPage = require("adv_dex.src.OptionsPage")
local Rows = require("src.ui.game3.option_rows")
local Kit = require("adv_dex.tests.kit")
local t = Kit.new()
local check = t.check

local groupsBefore, orderBefore = #Rows.GROUPS, #Rows.ORDER
check(OptionsPage.install(Rows, Settings), "page installed")
check(OptionsPage.install(Rows, Settings), "installing twice is fine")
check(#Rows.GROUPS == groupsBefore + 1 and #Rows.ORDER == orderBefore + 1, "one page added")
check(OptionsPage.install({}, Settings) == false, "no engine table: nothing installed")

-- Beside Advance Challenge's page, whichever loads first.
local function orderWith(order)
  OptionsPage.install({ GROUPS = {}, ORDER = order }, Settings)
  return table.concat(order, ",")
end
check(orderWith({ "group.battle", "group.x" }) == "group.battle,group.adv_dex,group.x", "after BATTLE OPTIONS")
check(orderWith({ "group.battle", "group.adv_challenge", "group.x" })
  == "group.battle,group.adv_challenge,group.adv_dex,group.x", "after CHALLENGE")
check(orderWith({ "group.x" }) == "group.x,group.adv_dex", "neither there: last")

-- The engine groups a row list the way the screens do.
local store = Kit.bucket()
local rows = {
  { id = "battleScene", label = "BATTLE SCENE" },
  { id = "battleStyle", label = "BATTLE STYLE" },
  { id = "buttonMode", label = "BUTTON MODE" },
}
OptionsPage.append(rows, Settings, store)
check(#rows == 3 + #Settings.ROWS, "the rows appended")
local opened, page
local view = Rows.group(rows, function(title, members) opened = { title = title, members = members } end)
for _, row in ipairs(view) do
  if row.id == OptionsPage.GROUP_ID then page = row end
  check(not row.id:find(OptionsPage.ROW_PREFIX, 1, true), "no loose row on the top page: " .. row.id)
end
check(page and page.value() == "8 OPTIONS", "ADVANCE DEX shows 8 OPTIONS")
if page then page.activate({}) end
check(opened and opened.title == "ADVANCE DEX" and #opened.members == 8, "A opens the page of eight rows")

-- A row of the page reads and steps the save bucket.
local wild = opened and opened.members[1]
check(wild and wild.label == "WILD" and wild.value() == "REGION", "the first row is WILD, on REGION")
if wild then wild.step(nil, 1) end
check(store.data["option.wild"] == "national" and wild.value() == "NATIONAL", "RIGHT sets NATIONAL in the save")
-- A row can show something else in place of its value.
local noticed = OptionsPage.append({}, Settings, store, nil, function(key)
  return key == "timeOfDay" and "NO CLOCK" or nil
end)
check(noticed[1].value() == "NATIONAL" and noticed[2].value() == "NO CLOCK", "TIME OF DAY says there is no clock")
t.finish()
