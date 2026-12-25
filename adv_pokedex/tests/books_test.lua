-- The regional Pokedexes: the game's own, or another mod's, one a region; and
-- the WHERE tab's pages by region.
local Books = dofile("adv_pokedex/src/dex/Books.lua")
local t = dofile("shared/tests/kit.lua").new()
local check = t.check

local function book(id, prefix)
  return { id = id, name = id:upper(), game = id .. "'s game", owns = function(map) return map:sub(1, 3) == prefix end }
end
local KANTO, HOENN, OWN = book("kanto", "FR_"), book("hoenn", "RSE"), { id = "own", name = "HOENN" }
local been = {}
local two = Books.new(function(all) return all and { KANTO, HOENN } or been end, function() return OWN end)
local alone = Books.new(function() return nil end, function() return OWN end)

check(#alone:list() == 1 and alone:list()[1] == OWN and alone:all()[1] == OWN, "alone, the game's own")
check(alone:regionOf("FR_X") == nil, "and no regions")
check(two:list()[1] == OWN, "another mod that is not ready yet")
been = { KANTO }
check(#two:list() == 1 and #two:all() == 2, "one book on show, and the two regions known")
check(two:regionOf("FR_X") == "kanto" and two:regionOf("RSE_X") == "hoenn", "whose map it is")

local rows = {}
for i = 1, 5 do rows[i] = { region = "hoenn", name = i } end
rows[6], rows[7] = { region = "kanto", name = 6 }, { name = "EVOLVE" }
check(alone:pages(rows, 5) == rows, "with one region the rows stay as they are")
local function said(list)
  local out = {}
  for i, row in ipairs(list) do
    out[i] = row.title and row.title .. row.page .. "/" .. row.pages or row.blank and "." or row.name
  end
  return table.concat(out, " ")
end
local want = "KANTO1/1 6 . . . HOENN1/2 1 2 3 4 HOENN2/2 5 . . . ANYWHERE1/1 EVOLVE"
check(said(two:pages(rows, 5)) == want, "pages by region: " .. said(two:pages(rows, 5)))
check(two:pages(rows, 5)[1].game == "kanto's game", "in the colour of its game")
local only = { { name = "EVOLVE" } }
check(two:pages(only, 5) == only, "nothing of a region: no titles")
check(#two:pages({}, 5) == 0, "nothing at all")
t.finish()
