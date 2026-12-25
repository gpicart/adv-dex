-- Driver: the debug menu's page of "A Tale Across the Sea" in the real game.
-- From a checkout of gpicart/adv-across-the-sea beside this one:
--
--   EMERALD_ROM=<path> FIRERED_ROM=<path> tools/driver.sh ../adv-dex/adv_debug/tests/drivers/sea.lua \
--     ../adv-dex/adv_debug
--
-- With the pad: to Kanto and back as the boat goes, a badge of each region,
-- a League, and the warp of one region.
local Kit = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_across_the_sea/tests/drivers/kit.lua")
local M, check, equal = Kit.M, Kit.check, Kit.equal

local PAGE = "A Tale Across the Sea"
local menu, regions

local function rowOf(label)
  for i, row in ipairs(menu:top().rows) do if row.label == label then return row, i end end
end
-- The pad to the row called `label`, and A unless `stay`.
local function choose(label, stay)
  local page = menu:top()
  for _ = 1, #page.rows do
    if page.rows[page.index].label == label then break end
    Kit.tap("down", 2)
  end
  check(page.rows[page.index] and page.rows[page.index].label == label, "the pad reaches " .. label)
  if not stay then Kit.tap("a", 4) end
end

-- The first time the professor waits there with a first Pokemon.
local function sail(name, id, map)
  menu:open()
  choose(PAGE)
  choose("Sail to " .. name)
  check(Kit.waitFor(function() return M.Map.current == map end, 3000), "landed: " .. Kit.where())
  Kit.waitFor(function() return not M.Warp._busy end)
  equal(regions()[1].id, id, "in " .. name)
  Kit.U.wait(120)
  Kit.shot("debug-landed-" .. id)
  Kit.finish("a")
end

local function start()
  menu = Kit.game.mods.exports.adv_debug.menu
  regions = Kit.game.mods.exports.adv_across_the_sea.regions
  menu:open()
  choose(PAGE, true)
  Kit.shot("debug-root")
  while menu:top() do Kit.tap("b", 4) end
end

local function there() sail("Kanto", "kanto", "FR_PALLET_TOWN") end

local function won()
  menu:open()
  choose(PAGE)
  choose("Kanto's badges")
  choose("Boulder Badge")
  choose("Cascade Badge")
  Kit.shot("debug-badges")
  Kit.tap("b", 4)
  choose("Hoenn's badges")
  choose("All of them")
  Kit.tap("b", 4)
  choose("Hoenn's League won")
  Kit.shot("debug-page")
  equal(regions()[1].badges() .. " " .. regions()[2].badges(), "2 8", "each region's badges")
  check(regions()[2].league() and not regions()[1].league(), "only Hoenn's League")
end

local function warp()
  choose("Warp in Kanto")
  Kit.shot("debug-warp")
  equal(menu:top().tabs[4], "Sevii Islands", "Kanto's tabs")
  check(rowOf("Pallet Town") and not rowOf("Littleroot Town"), "and only its towns")
  choose("Pewter City")
  Kit.shot("debug-place")
  choose("Pewter City")
  check(Kit.waitFor(function() return M.Map.current == "FR_PEWTER_CITY" end), "goes there: " .. Kit.where())
end

local function back()
  Kit.waitFor(function() return not M.Warp._busy end)
  Kit.finish("b")
  sail("Hoenn", "hoenn", "EM_SLATEPORT_CITY")
end

return Kit.run("debug", { start, there, won, warp, back })
