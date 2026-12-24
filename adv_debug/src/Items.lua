-- Items (a tab a pocket, every item of the game with how many the bag
-- holds), Money and Coins.
local MODULE = ...
local List = require(MODULE:gsub("Items$", "List"))
local Number = require(MODULE:gsub("Items$", "Number"))
local Catalog = require(MODULE:gsub("Items$", "Catalog"))

local Items = {}

Items.ORDER = { items = 30, money = 40, coins = 41 }
Items.HINT = "A: count   %s: tab   LEFT/RIGHT: page   B: back"
Items.MAX_MONEY = 999999
-- One is all there is to have, so A gives it or takes it away.
local SINGLE = { KEY_ITEMS = true, TM_CASE = true }

local function setCount(ctx, id, count)
  if ctx.parts.Bag.set(ctx.session().bag, id, count) ~= count then return false, "the pocket is full" end
  return true
end

-- The machines the bag has not, until it is full.
local function giveMachines(ctx, rows)
  local Bag, bag, given = ctx.parts.Bag, ctx.session().bag, 0
  for _, row in ipairs(rows) do
    if not Bag.has(bag, row.id) and Bag.add(bag, row.id, 1) then given = given + 1 end
  end
  return given
end

local function flip(ctx, list, row, have)
  local count = have > 0 and 0 or 1
  ctx.menu:edit(list, function() return setCount(ctx, row.id, count) end,
    row.label .. (count == 1 and " given" or " taken"))
end

local function askCount(ctx, list, row, have)
  ctx.menu:push(Number.new({ title = row.label, label = "In the bag", value = math.max(1, have), min = 0,
    max = ctx.parts.ItemsData.slotMax(row.pocket),
    onSet = function(count)
      ctx.menu:edit(list, function() return setCount(ctx, row.id, count) end, ("%s, %d"):format(row.label, count))
    end }))
end

local function itemRow(ctx, row)
  local have = ctx.parts.Bag.get(ctx.session().bag, row.id)
  return { label = row.label, value = tostring(have), colour = have > 0 and "green" or nil,
    action = function(list)
      if SINGLE[row.pocket] then flip(ctx, list, row, have) else askCount(ctx, list, row, have) end
    end }
end

local function machinesRow(ctx, items)
  return { label = "Every TM and HM", action = function(list)
    local given = 0
    ctx.menu:edit(list, function() given = giveMachines(ctx, items) end)
    list:say(given .. " given")
  end }
end

local function open(ctx)
  local tabs, pockets = {}, {}
  for i, pocket in ipairs(Catalog.POCKETS) do tabs[i], pockets[i] = pocket[2], ctx.catalog:pocketItems(pocket[1]) end
  ctx.menu:push(List.new({ title = "Items", tabs = tabs, hint = Items.HINT:format(ctx.menu.env.tabKey()),
    rows = function(list)
      local rows = {}
      if Catalog.POCKETS[list.tab][1] == "TM_CASE" then rows[1] = machinesRow(ctx, pockets[list.tab]) end
      for _, row in ipairs(pockets[list.tab]) do rows[#rows + 1] = itemRow(ctx, row) end
      return rows
    end }))
end

local function kinds(session)
  local n = 0
  for _, slots in pairs(session.bag.pockets or {}) do n = n + #slots end
  return n .. " kinds"
end

-- A root row that asks for an amount.  opts: order, label, max, step, big,
-- get(session), set(session, value).
local function amountRow(ctx, opts)
  local function now() return opts.get(ctx.session()) end
  local function ask(list)
    ctx.menu:push(Number.new({ title = opts.label, label = opts.label, value = now(), min = 0, max = opts.max,
      step = opts.step, big = opts.big,
      onSet = function(value)
        ctx.menu:edit(list, function() opts.set(ctx.session(), value) end, opts.label .. " " .. value)
      end }))
  end
  ctx.menu:add({ order = opts.order, label = opts.label, value = function() return tostring(now()) end, action = ask })
end

function Items.install(menu, parts, catalog)
  local Coins = parts.Bag.Coins
  local ctx = { menu = menu, parts = parts, catalog = catalog,
    session = function() return parts.Runtime.getSession() end }
  menu:add({ order = Items.ORDER.items, label = "Items", value = function() return kinds(ctx.session()) end,
    action = function() open(ctx) end })
  amountRow(ctx, { order = Items.ORDER.money, label = "Money", max = Items.MAX_MONEY, step = 1000, big = 100000,
    get = function(session) return tonumber(session.money) or 0 end,
    set = function(session, value) session.money = value end })
  amountRow(ctx, { order = Items.ORDER.coins, label = "Coins", max = Coins.MAX_COINS, step = 100, big = 1000,
    get = Coins.get, set = function(session, value) Coins.set(session, value) end })
end

return Items
