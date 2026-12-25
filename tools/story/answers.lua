-- Screens of the story that the engine's tests do not answer (v0.4.20): the
-- PokeNav lesson, now opened from the START menu, the Space Center's "choose
-- three", and the nickname of a gift that went to the PC.
local Answers = { TEAM = 3 }

local function pokenavLesson(game, U)
  local top = require("src.ui.game3.stack").top()
  if type(top) ~= "table" or top.id ~= "start" then return false end
  local StartMenu = require("src.ui.game3.start_menu")
  for i, entry in ipairs(StartMenu.ENTRIES or {}) do
    if entry.id == "pokenav" and StartMenu.cursor ~= i then
      U.tap(game, "down")
      U.wait(8)
      return true
    end
  end
  U.tap(game, "a")
  U.wait(30)
  return true
end

local function chosen(menu, slot)
  for _, taken in ipairs(menu._chooseOrder or {}) do
    if taken == slot then return true end
  end
  return false
end

local function pickNext(game, U, menu)
  if #(menu._chooseOrder or {}) >= Answers.TEAM then
    U.tap(game, "start")
    U.wait(10)
  elseif chosen(menu, menu.cursor) then
    U.tap(game, "down")
    U.wait(8)
    return
  end
  U.tap(game, "a")
end

local function chooseThree(game, U)
  local menu = require("src.ui.game3.party_menu")
  if not menu.isOpen() or (menu.mode ~= "choose_multi" and menu.mode ~= "action") then return false end
  U.wait(30)
  if menu.mode == "action" then U.tap(game, "a") else pickNext(game, U, menu) end
  U.wait(20)
  return true
end

-- START goes to OK, and an empty name leaves the Pokemon's own.
local function noNickname(game, U)
  if not require("src.ui.game3.naming").isOpen() then return false end
  U.tap(game, "start")
  U.wait(10)
  U.tap(game, "a")
  U.wait(20)
  return true
end

function Answers.install(S, U)
  local settle = S.settle
  function S.settle(game, opts)
    opts = opts or {}
    local inner = opts.onIdleUi
    local function onIdleUi()
      if S.vmRunning() and (pokenavLesson(game, U) or noNickname(game, U)) then return true end
      if inner and inner() then return true end
      return S.vmRunning() and chooseThree(game, U)
    end
    return settle(game, setmetatable({ onIdleUi = onIdleUi }, { __index = opts }))
  end
end

return Answers
