-- What the story bot's suites share: checks that count.
package.path = "./?.lua;" .. package.path
local Kit = {}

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
  function t.raises(fn, words, msg)
    local ok, err = pcall(fn)
    return t.check(not ok and tostring(err):find(words, 1, true) ~= nil, msg .. ": " .. tostring(err))
  end
  function t.finish()
    print(("%d/%d checks passed"):format(t.checks - t.failures, t.checks))
    os.exit(t.failures == 0 and 0 or 1)
  end
  return t
end

return Kit
