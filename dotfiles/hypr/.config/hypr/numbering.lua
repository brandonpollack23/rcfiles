-- Plain workspace numbers: one list, 1, 2, 3..., across every monitor.
--
-- Omarchy 4.6 gives each monitor a block of ten (default/hypr/monitor-workspaces.lua):
-- SUPER + 1 on the third monitor it ever saw is workspace 21, and workspaces
-- are renumbered into their monitor's block on every config load and monitor
-- change. That undoes workspaces.lua, which numbers the open ones from 1, and
-- has no setting. So hyprland.lua loads this in that module's place.
--
-- Omarchy's module is still loaded, for the part that has nothing to do with
-- numbers: telling monitors apart by make, model and serial, which the display
-- panel's saved settings go by. Its event handlers, which do the renumbering,
-- are dropped, and what its keys call is replaced.

local on = hl.on
hl.on = function() end
local loaded, M = pcall(dofile, package.searchpath("default.hypr.monitor-workspaces", package.path))
hl.on = on
if not loaded then
  error(M)
end

-- Working out a workspace's id also writes down which monitor is on which
-- connector, for omarchy-hyprland-monitor-identity to read. Without its
-- handlers nothing else keeps that current.
local blockId = M.workspace_id
local function track()
  blockId({ name = "" }, 1)
end
hl.on("hyprland.start", track)
hl.on("config.reloaded", track)
hl.on("monitor.added", track)
-- A monitor being removed is still listed until its teardown is over.
hl.on("monitor.removed", function()
  hl.timer(track, { timeout = 1, type = "oneshot" })
end)

function M.workspace_id(_, slot)
  return slot
end

function M.reconcile() end

-- Where a workspace is open is where SUPER + its number goes, on whichever
-- monitor that is.
function M.focus(slot)
  return hl.dsp.focus({ workspace = tostring(slot) })
end

function M.move_window(slot, follow)
  return hl.dsp.window.move({ workspace = tostring(slot), follow = follow ~= false })
end

-- The workspace keeps its number. Checked first, since Hyprland shows an error
-- for a direction with no monitor in it.
function M.move_to_monitor(direction)
  local function move()
    if hl.get_monitor(direction) then
      hl.dispatch(hl.dsp.workspace.move({ monitor = direction }))
    end
  end
  -- What SUPER + ? runs for the key.
  o.bind_expressions[move] = string.format("o.workspaces.move_to_monitor(%q)", direction)
  return move
end

return M
