-- What is compared before closing the game and after CONTINUE, and the report
-- that goes from one run to the next.
local t = dofile("tools/story/tests/kit.lua").new()
local Reopen = require("tools.story.reopen")
local Report = require("tools.story.report")

local session = { map = "EM_ROUTE101", x = 3, y = 4, money = 10,
  party = { { species = 255, level = 20, exp = 900, moves = { 10, 45 } } } }
local before = Reopen.snapshot(session, { adv_exp = { ["option.levelCap"] = "on", deep = { a = 1 } } })
local after = Reopen.snapshot(session, { adv_exp = { deep = { a = 1 } } })
t.equal(#Reopen.missing(before, before), 0, "the same save misses nothing")
t.equal(table.concat(Reopen.missing(before, after), ";"), "mods/adv_exp/option.levelCap = on", "a lost option")
session.party[1].level = 19
t.equal(#Reopen.missing(before, Reopen.snapshot(session, nil)), 3, "a Pokemon that changed, and the mods' lines")

local path = os.tmpname()
Reopen.write(path, before)
t.equal(table.concat(Reopen.read(path), "|"), table.concat(before, "|"), "written and read back")

local report = Report.new(path, "a run")
report:open("woods")
report:pass()
report:fail("a \"quoted\"\nline")
report:gave("ITEM_MAX_REPEL 1")
report:close(7, { map = "EM_PETALBURG_WOODS", badges = 1, level = 20, memory = 140 })
local text = report:text()
report:keep(path)
local again = Report.new(path, "a run")
again:recall(path)
os.remove(path)
t.equal(again:text(), text, "the next run's report goes on from this one's")
t.finish()
