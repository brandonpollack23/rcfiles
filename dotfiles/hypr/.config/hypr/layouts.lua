-- The layouts SUPER + ALT + L cycles a workspace through: ultrawide focus (the
-- centered master from looknfeel.lua), work/reference, dwindle, work
-- stack/reference and scrolling.
--
-- A workspace nothing was picked for is in dwindle (general.layout in
-- looknfeel.lua), or in ultrawide focus while it's on an ultrawide monitor.
--
-- Both work/reference ones have a narrow reference column on one side and the
-- work on the rest. Work/reference is master, with the work in a wide master
-- and the reference windows stacked in the column. Work stack/reference is
-- dwindle with its first split moved over to make the column, so the work
-- side splits either way (SUPER + ALT + J), which a master stack can't.
-- layouts/master.lua keeps a preset's orientation, mfact or ratio on the
-- workspace.
--
-- An open special workspace (the scratchpad) is cycled rather than the one
-- under it.
--
-- Each choice is saved where Omarchy's default/hypr/workspace-layouts.lua
-- loads it from on every config load, as a call to M.use below.

local paths = require("default.hypr.paths")
local master = require("hypr.layouts.master")
-- Loaded here so o.workspace_mode exists to be replaced below; Omarchy's
-- default/hypr/workspace-layouts.lua would only load it after this file.
require("default.hypr.workspace-modes")

local M = {}

-- Share of the screen the reference column gets, and which side it is on:
-- 1138 of 3840 px, as resized by hand on the Clojure workspace.
local REFERENCE_WIDTH = 0.296
local REFERENCE_SIDE = "left"

-- `sketch` is how the bar's layout indicator draws a preset: its columns from
-- the left as width or width:rows (M.status).
M.presets = {
  focus = { label = "Ultrawide focus", layout = "master", sketch = "1:2 2 1:2" },
  reference = {
    label = "Work/reference",
    layout = "master",
    -- The orientation names the side the master goes on.
    orientation = REFERENCE_SIDE == "left" and "right" or "left",
    mfact = 1 - REFERENCE_WIDTH,
    sketch = REFERENCE_SIDE == "left" and "2:2 5" or "5 2:2",
  },
  dwindle = { label = "Dwindle", layout = "dwindle", sketch = "1 1:2" },
  reference_stack = {
    label = "Work stack/reference",
    layout = "dwindle",
    -- The first split's ratio, the left side's share times two. Which side
    -- the reference ends up on is the window order's, left for the first.
    ratio = 2 * (REFERENCE_SIDE == "left" and REFERENCE_WIDTH or 1 - REFERENCE_WIDTH),
    sketch = REFERENCE_SIDE == "left" and "2 5:2" or "5:2 2",
  },
  scrolling = { label = "Scrolling", layout = "scrolling", sketch = "1 1 1" },
}

-- Work stack/reference comes after dwindle, not before: going on to plain
-- dwindle keeps the tree and so its narrow first split.
M.CYCLE = { "focus", "reference", "dwindle", "reference_stack", "scrolling" }

local DIR = paths.state_home .. "/omarchy/workspace-layouts"

-- Preset keys by workspace key (master.key: the id, or a special one's name),
-- and the rules they made.
local chosen = {}
local rules = {}

-- Pick a preset for a workspace: its rule, and what layouts/master.lua sends.
function M.use(id, key)
  local preset = M.presets[key]
  if not preset then
    return
  end
  chosen[id] = key
  local rule = { workspace = id, layout = preset.layout }
  if preset.orientation then
    rule.layout_opts = { orientation = preset.orientation }
  end
  if rules[id] then
    rules[id]:set_enabled(false)
  end
  rules[id] = hl.workspace_rule(rule)
end

-- A monitor at least this many times as wide as it is tall is an ultrawide:
-- 21:9 is 2.3 and 16:9 is 1.8.
local ULTRAWIDE_RATIO = 2

-- The rules putting ultrawides' workspaces in focus, by monitor name.
local ultrawides = {}

local function isUltrawide(monitor)
  local width, height = monitor.width, monitor.height
  if monitor.transform % 2 == 1 then
    width, height = height, width
  end
  return width / height >= ULTRAWIDE_RATIO
end

-- Make focus the default on the ultrawides there are now, and only on them.
local function fitDefaults()
  local wide = {}
  for _, monitor in ipairs(hl.get_monitors()) do
    if isUltrawide(monitor) then
      wide[monitor.name] = true
    end
  end
  for name, rule in pairs(ultrawides) do
    if not wide[name] then
      rule:set_enabled(false)
      ultrawides[name] = nil
    end
  end
  local added = false
  for name in pairs(wide) do
    if not ultrawides[name] then
      ultrawides[name] = hl.workspace_rule({ workspace = "m[" .. name .. "]", layout = M.presets.focus.layout })
      added = true
    end
  end
  -- The last matching rule wins, so the choices go back on top of a new one.
  if added then
    for id, key in pairs(chosen) do
      M.use(id, key)
    end
  end
end

-- Now for a config reload, and on the events for the rest: at login the config
-- is read before there are any monitors.
fitDefaults()
hl.on("monitor.added", fitDefaults)
hl.on("monitor.removed", fitDefaults)
hl.on("monitor.layout_changed", fitDefaults)

-- Hyprland doesn't look at the rules again for a workspace moved to another
-- monitor. Enabling one that's already on makes it, and changes nothing else.
hl.on("workspace.move_to_monitor", function()
  hl.timer(function()
    for _, rule in pairs(ultrawides) do
      rule:set_enabled(true)
    end
  end, { timeout = 20, type = "oneshot" })
end)

-- A special workspace's colon would read as part of a module name.
local function path(id)
  return DIR .. "/" .. id:gsub(":", "-") .. ".lua"
end

local function save(id, key)
  os.execute("mkdir -p '" .. DIR .. "'")
  local file = io.open(path(id), "w")
  if file then
    file:write(string.format('require("hypr.layouts").use("%s", "%s")\n', id, key))
    file:close()
  end
end

-- Drop a workspace's choice, rule and saved file, for the config's layout.
function M.forget(id)
  if rules[id] then
    rules[id]:set_enabled(false)
  end
  rules[id] = nil
  chosen[id] = nil
  os.remove(path(id))
end

-- A workspace renumbered from `from` to `to` (workspaces.lua) takes its choice
-- along, and one saved for a workspace that had `to` before goes.
function M.move(from, to)
  local key = chosen[from]
  M.forget(from)
  M.forget(to)
  if key then
    M.use(to, key)
    save(to, key)
  end
end

-- The preset a workspace is in. The saved choice unless something else changed
-- its layout since, then the first plain preset with the layout it has.
local function current(workspace)
  local key = chosen[master.key(workspace)]
  if key and M.presets[key].layout == workspace.tiled_layout then
    return key
  end
  for _, name in ipairs(M.CYCLE) do
    local preset = M.presets[name]
    if preset.layout == workspace.tiled_layout and not preset.mfact and not preset.ratio then
      return name
    end
  end
  return M.CYCLE[1]
end

-- What layouts/master.lua keeps on a workspace: a master preset, or one with
-- a split ratio.
master.presetOf = function(workspace)
  local preset = M.presets[current(workspace)]
  if preset.layout == "master" or preset.ratio then
    return preset
  end
end

-- The shown workspace's preset for the bar's layout indicator, as its sketch
-- and label (the workspace bar's layoutLua in omarchy/shell.json).
function M.status()
  local workspace = master.shown()
  if not workspace then
    return ""
  end
  local preset = M.presets[current(workspace)]
  return preset.sketch, preset.label
end

-- SUPER + ALT + L: the shown workspace's next preset.
function M.cycle()
  local workspace = master.shown()
  if not workspace then
    return
  end
  local id = master.key(workspace)
  local from = current(workspace)
  local next = M.CYCLE[1]
  for index, key in ipairs(M.CYCLE) do
    if key == from then
      next = M.CYCLE[index % #M.CYCLE + 1]
    end
  end
  M.use(id, next)
  -- Saved only after the preset is sent: writing the file makes Hyprland
  -- reload its config, and the reload drops applySoon's pending timer.
  master.applySoon(id, function()
    save(id, next)
    -- Hyprland sends no event for a changed layout, so tell the bar.
    hl.exec_cmd("omarchy-shell -q brandonpollack23.beautiful-workspace-bar resync")
  end)
  hl.notification.create({ text = "Workspace layout: " .. M.presets[next].label, duration = 1500 })
end

-- Omarchy 4.5's own workspace modes (default/hypr/workspace-modes.lua) are
-- folded into the presets. Its toggle, menu and saved files call
-- o.workspace_mode; left alone, each call adds a workspace rule nothing here
-- can disable, which holds the workspace in that layout however the cycle
-- sets it. A dwindle or scrolling mode becomes the preset of that name.
-- Floating isn't wanted at all, so it fails: the toggle then saves nothing.
-- A default is dropped: the default here goes by the monitor, and Omarchy's
-- would override looknfeel.lua's with general.layout.
function o.workspace_mode(spec)
  if spec.default then
    return
  end
  if spec.mode == "floating" then
    error("floating workspaces are disabled in hypr/layouts.lua")
  end
  M.use(tostring(spec.workspace), spec.mode)
end

return M
