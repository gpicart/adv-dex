-- The save's protection: the first debug change of a session copies the
-- save's file beside itself (<file>.pre-debug).  The copy is never
-- overwritten, so it stays the save as it was before the first debug change
-- ever made to it; delete it by hand to start again.
local Backup = {}

Backup.SUFFIX = ".pre-debug"

-- `fs` answers getInfo, read and write, as love.filesystem does.  Answers
-- "copied", "kept" (the copy was already there) or "none" (never saved).
-- A copy that cannot be written is an error: no change without it.
function Backup.copyOnce(fs, path)
  local copy = path .. Backup.SUFFIX
  if fs.getInfo(copy) then return "kept" end
  if not fs.getInfo(path) then return "none" end
  local body = assert(fs.read(path), "cannot read the save")
  assert(fs.write(copy, body), "cannot write the save's copy")
  return "copied"
end

-- Answers touch(), to be called before every debug change.  `where()`
-- answers the file system and the save's path; `log(text)`, the mod's.
function Backup.new(where, log)
  local done = {}
  return function()
    local fs, path = where()
    if done[path] then return end
    local result = Backup.copyOnce(fs, path)
    done[path] = true
    log(("first debug change; the save's copy %s: %s"):format(path .. Backup.SUFFIX, result))
  end
end

return Backup
