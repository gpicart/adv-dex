-- The DexNav on SELECT, the way the game registers an item there: SELECT in
-- the DexNav puts it on the button and takes it off, and SELECT on the map
-- opens it.  The button holds one thing, so registering an item takes the
-- DexNav's place, and the DexNav an item's.
local Select = {}

local KEY = "select"

-- The game writes no item as nil, or as 0 in Ruby and Sapphire.
local function hasItem(session)
  local item = session and session.registeredItem
  return item ~= nil and tonumber(item) ~= 0
end

-- Where the game itself lets a registered item be used.
local function free(parts, session)
  if parts.Runtime.uiBusy() or parts.Field.locked or parts.Player.boulderPush then return false end
  if parts.UnionRoom.isUnionMap(parts.Map.current) then return false end
  if parts.Link.link and parts.Link.inLinkRoom() then return false end
  return not (parts.Pike.inBattlePike(session) or parts.Pyramid.inPyramid(session))
end

-- `parts`: Game3 and the modules `free` reads; `save`, the mod's bucket;
-- `on()`, DEXNAV's value; `open(held)` shows the DexNav.  Answers
-- { get(), toggle() } for its screens.
function Select.install(parts, save, on, open)
  local function get() return save:get(KEY) == true and not hasItem(parts.Runtime.getSession()) end

  local function toggle()
    local set = not get()
    if set then parts.Runtime.getSession().registeredItem = nil end
    save:set(KEY, set or nil)
  end

  local handle = parts.Game3._handleRegisteredItem
  function parts.Game3:_handleRegisteredItem(...)
    if not (on() and get()) then return handle(self, ...) end
    if self.input:wasPressed("select") and free(parts, self.session) then open(true) end
  end
  return { get = get, toggle = toggle }
end

return Select
