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

-- Presses `button` until `done()`; false when it never comes.
local function pressUntil(game, U, button, tries, done)
  for _ = 1, tries do
    if done() then return true end
    U.tap(game, button)
    U.wait(10)
  end
  return done()
end

-- Hoenn's title, a machine of its own: what the menu's first row says.
local function hoennMenu(game, U)
  local title = game.boot.custom
  pressUntil(game, U, "a", 400, function() return title.title or title.menu end)
  if not pressUntil(game, U, "start", 600, function() return title.menu end) then return nil end
  return title.menu.items[1]
end

-- Kanto's: CONTINUE comes first whenever there is a save.
local function kantoMenu(game, U)
  local boot = game.boot
  if not pressUntil(game, U, "start", 600, function() return boot.phase == "menu" end) then return nil end
  return boot.hasContinue and boot.menuIndex == 1 and "CONTINUE" or "NEW GAME"
end

-- From the title to the field, with the buttons.  B skips Kanto's
-- "previously on your quest".
function Reopen.continue(game, S, U)
  local first = (game.boot.custom and hoennMenu or kantoMenu)(game, U)
  assert(first, "no main menu after the title")
  U.wait(60)
  assert(first == "CONTINUE", "the main menu opens on " .. first .. ", not CONTINUE")
  U.tap(game, "a")
  for frame = 1, 1200 do
    if game.phase ~= "boot" and game.phase ~= "quest_log" and S.session() and S.mapNow() then break end
    if game.phase == "quest_log" and frame % 10 == 0 then U.tap(game, "b") end
    U.wait(1)
  end
  U.wait(60)
  S.settle(game)
end

return Reopen
