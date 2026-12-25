-- Saves as the game does, and in a new run picks CONTINUE on the title: what
-- a mod keeps in the save has to come back.  tools/story/run.sh closes the
-- game in between.
local Reopen = { CODE = 75 }

-- A mod's bucket as sorted lines, "mod/key/key = value".
function Reopen.lines(value, path, out)
  out = out or {}
  if type(value) ~= "table" then
    out[#out + 1] = path .. " = " .. tostring(value)
    return out
  end
  for key, item in pairs(value) do Reopen.lines(item, path .. "/" .. tostring(key), out) end
  return out
end

function Reopen.snapshot(session, mods)
  local out = Reopen.lines(mods or {}, "mods")
  for i, mon in ipairs(session.party) do
    out[#out + 1] = ("party/%d = %s %s %s %s"):format(i, mon.species, mon.level, mon.exp, table.concat(mon.moves, " "))
  end
  Reopen.lines({ map = session.map, x = session.x, y = session.y, money = session.money }, "session", out)
  table.sort(out)
  return out
end

-- Lines of one list that the other lacks.
function Reopen.missing(from, to)
  local there, out = {}, {}
  for _, line in ipairs(to) do there[line] = true end
  for _, line in ipairs(from) do
    if not there[line] then out[#out + 1] = line end
  end
  return out
end

function Reopen.write(path, lines)
  local file = assert(io.open(path, "w"))
  file:write(table.concat(lines, "\n"), "\n")
  file:close()
end

function Reopen.read(path)
  local lines = {}
  for line in io.lines(path) do lines[#lines + 1] = line end
  return lines
end

local function menuOf(game, U)
  local title = game.boot.custom
  for _ = 1, 400 do
    if title.title or title.menu then break end
    U.tap(game, "a")
    U.wait(8)
  end
  for _ = 1, 600 do
    if title.menu then break end
    U.tap(game, "start")
    U.wait(10)
  end
  return title.menu
end

-- From the title to the field, with the buttons.
function Reopen.continue(game, S, U)
  local menu = assert(menuOf(game, U), "no main menu after the title")
  U.wait(60)
  assert(menu.items[1] == "CONTINUE", "the main menu opens on " .. tostring(menu.items[1]) .. ", not CONTINUE")
  U.tap(game, "a")
  for _ = 1, 1200 do
    if game.phase ~= "boot" and S.session() and S.mapNow() then break end
    U.wait(1)
  end
  U.wait(60)
  S.settle(game)
end

return Reopen
