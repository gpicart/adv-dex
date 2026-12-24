-- What the suites share: the mod's modules, checks that count and a pad.
package.path = "./?.lua;" .. package.path
local Kit = {}

function Kit.module(name) return require("adv_debug.src." .. name) end

function Kit.new()
  local t = { failures = 0, checks = 0 }
  function t.check(cond, msg)
    t.checks = t.checks + 1
    if not cond then t.failures = t.failures + 1; print("FAIL " .. msg) end
    return cond
  end
  function t.equal(got, want, msg)
    return t.check(got == want, ("%s: %s, not %s"):format(msg, tostring(got), tostring(want)))
  end
  function t.finish()
    print(("%d/%d checks passed"):format(t.checks - t.failures, t.checks))
    os.exit(t.failures == 0 and 0 or 1)
  end
  return t
end

-- An input with one button pressed.
function Kit.pad(key) return { wasPressed = function(_, asked) return asked == key end } end

return Kit
