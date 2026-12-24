-- A number on a page of its own: a level, an IV, an amount.  Up and down
-- one, right and left ten; up from the most goes to the least and down from
-- the least to the most.  A sets it and goes back, B goes back.
local MODULE = ...
local List = require(MODULE:gsub("Number$", "List"))

local Number = {}

Number.HINT = "UP/DOWN: %d   LEFT/RIGHT: %d   A: set   B: back"

-- The value after `key`; opts: min, max, step (1), big (10).
function Number.press(value, key, opts)
  local step, big = opts.step or 1, opts.big or 10
  if key == "up" then return value + step > opts.max and opts.min or value + step end
  if key == "down" then return value - step < opts.min and opts.max or value - step end
  if key == "right" then return math.min(opts.max, value + big) end
  return math.max(opts.min, value - big)
end

-- opts: title, label, value, min, max, step, big, format(value),
-- onSet(value).
function Number.new(opts)
  local value = math.max(opts.min, math.min(opts.max, opts.value or opts.min))
  local format = opts.format or tostring
  local page = List.new({
    title = opts.title, hint = Number.HINT:format(opts.step or 1, opts.big or 10),
    rows = function() return { { label = opts.label, value = format(value) } } end,
  })
  function page.keys(self, pressed)
    if pressed("b") then return "back" end
    if pressed("a") then
      opts.onSet(value)
      return "back"
    end
    for _, key in ipairs({ "up", "down", "left", "right" }) do
      if pressed(key) then
        value = Number.press(value, key, opts)
        self:refresh()
        return true
      end
    end
    return false
  end
  return page
end

return Number
