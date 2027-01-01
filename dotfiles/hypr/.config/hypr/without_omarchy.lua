-- Stands in for Omarchy's Hyprland config on a machine without it. hyprland.lua
-- runs this in place of Omarchy's bootstrap, and the rest of the config then
-- loads as it is: this has the `o` helpers it calls, the default.hypr modules
-- it requires, and enough keys of Omarchy's to get around.
--
-- A key whose command is one of Omarchy's, or a program that isn't installed,
-- isn't bound, rather than doing nothing when pressed.

local home = os.getenv("HOME") or ""

package.path = home .. "/.config/?.lua;" .. package.path

local function env_or(name, fallback)
  local value = os.getenv(name)
  return value and value ~= "" and value or fallback
end

local paths = {
  home = home,
  config_home = env_or("XDG_CONFIG_HOME", home .. "/.config"),
  state_home = env_or("XDG_STATE_HOME", home .. "/.local/state"),
  omarchy_path = env_or("OMARCHY_PATH", "/usr/share/omarchy"),
}

local function present(program)
  for directory in env_or("PATH", "/usr/local/bin:/usr/bin"):gmatch("[^:]+") do
    local file = io.open(program:find("/", 1, true) and program or directory .. "/" .. program)
    if file then
      file:close()
      return true
    end
  end
  return false
end

-- The first command of `commands` whose program is installed, or nil.
local function first(commands)
  for _, command in ipairs(commands) do
    if present(command:match("^%S+")) then
      return command
    end
  end
end

-- The command to run for what o.bind was given, or nil when it can't run here.
local function command_from(value)
  if type(value) == "table" then
    if value.launch then
      value = value.launch
    elseif value.webapp then
      value = "xdg-open '" .. value.webapp .. "'"
    elseif value.omarchy == "files" then
      value = 'xdg-open "$HOME"'
    else
      return nil
    end
  end
  if not present("uwsm-app") then
    value = value:gsub("uwsm%-app %-%- ", "")
  end
  -- hypr-workspace-menu asks through Omarchy's menu.
  if value:find("omarchy-", 1, true) or value:find("^omarchy ") or value:find("^hypr%-workspace%-menu") then
    return nil
  end
  return present(value:gsub("^setsid ", ""):match("^%S+")) and value or nil
end

o = { bind_commands = {}, bind_expressions = {} }

-- Dispatchers aren't strings or plain option tables, so they're told apart by
-- what a table can hold.
local function is_command(value)
  return type(value) == "string"
    or type(value) == "table" and (value.launch or value.webapp or value.omarchy) ~= nil
end

function o.bind(keys, description, dispatcher, options)
  if is_command(dispatcher) then
    local command = command_from(dispatcher)
    if not command then
      return
    end
    dispatcher = hl.dsp.exec_cmd(command)
  end
  options = options or {}
  options.description = description
  hl.bind(keys, dispatcher, options)
end

function o.rebind(keys, ...)
  hl.unbind(keys)
  o.bind(keys, ...)
end

function o.bind_hold(keys, press_description, press, release_description, release)
  o.bind(keys, press_description, press)
  -- As Omarchy binds it, so it still runs when a modifier was let go first.
  o.bind(keys, release_description, release, {
    release = true,
    transparent = true,
    ignore_mods = true,
    non_consuming = true,
  })
end

function o.launch(command)
  return (present("uwsm-app") and "uwsm-app -- " or "") .. command
end

function o.launch_on_start(command)
  hl.on("hyprland.start", function()
    hl.exec_cmd(o.launch(command))
  end)
end

function o.window(match, rules)
  rules.match = type(match) == "string" and { class = match } or match
  hl.window_rule(rules)
end

function o.transparent_window(match, opacity)
  o.window(match, { opacity = opacity or "0.985 0.96" })
end

-- Omarchy's keys for the basics; bindings.lua goes on top, as it does there.
local function defaults()
  hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
  -- looknfeel.lua's hyprfocus animation is in this curve.
  hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })

  local terminal = first({ "rex-rune", "ghostty", "foot", "kitty", "alacritty", "xterm" })
  if terminal then
    o.bind("SUPER + RETURN", "Terminal", terminal)
  end
  local launcher = first({ "fuzzel", "walker", "tofi-drun --drun-launch=true", "wofi --show drun", "rofi -show drun" })
  if launcher then
    o.bind("SUPER + SPACE", "Launch apps", launcher)
  end
  -- Omarchy's is a menu, on SUPER + ESCAPE.
  o.bind("SUPER + SHIFT + ESCAPE", "Log out", hl.dsp.exit())

  o.bind("SUPER + W", "Close window", hl.dsp.window.close())
  o.bind("SUPER + Q", "Close window", hl.dsp.window.close())
  o.bind("SUPER + T", "Toggle window floating/tiling", hl.dsp.window.float({ action = "toggle" }))
  o.bind("SUPER + F", "Full screen", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
  o.bind("SUPER + ALT + F", "Full width", hl.dsp.window.fullscreen({ mode = "maximized" }))
  o.bind("SUPER + G", "Toggle window grouping", hl.dsp.group.toggle())
  o.bind("SUPER + S", "Toggle scratchpad", hl.dsp.workspace.toggle_special("scratchpad"))
  o.bind("ALT + TAB", "Focus on next window", hl.dsp.window.cycle_next())
  o.bind("SUPER + mouse:272", "Move window", hl.dsp.window.drag(), { mouse = true })
  o.bind("SUPER + mouse:273", "Resize window", hl.dsp.window.resize(), { mouse = true })

  for key, direction in pairs({ LEFT = "l", RIGHT = "r", UP = "u", DOWN = "d" }) do
    local name = key:lower()
    o.bind("SUPER + " .. key, "Focus on " .. name .. " window", hl.dsp.focus({ direction = direction }))
    o.bind("SUPER + SHIFT + " .. key, "Swap window " .. name, hl.dsp.window.swap({ direction = direction }))
    o.bind("SUPER + SHIFT + ALT + " .. key, "Move workspace to " .. name .. " monitor", hl.dsp.workspace.move({ monitor = direction }))
  end

  -- By keycode, as Omarchy does, since bindings.lua unbinds one of them.
  for workspace = 1, 10 do
    local key, id = "code:" .. workspace + 9, tostring(workspace)
    o.bind("SUPER + " .. key, "Switch to workspace " .. id, hl.dsp.focus({ workspace = id }))
    o.bind("SUPER + SHIFT + " .. key, "Move window to workspace " .. id, hl.dsp.window.move({ workspace = id }))
    o.bind("SUPER + SHIFT + ALT + " .. key, "Move window silently to workspace " .. id, hl.dsp.window.move({ workspace = id, follow = false }))
  end

  local function media(key, description, command)
    o.bind(key, description, command, { locked = true, repeating = true })
  end
  media("XF86AudioRaiseVolume", "Volume up", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+")
  media("XF86AudioLowerVolume", "Volume down", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
  media("XF86MonBrightnessUp", "Brightness up", "brightnessctl set 5%+")
  media("XF86MonBrightnessDown", "Brightness down", "brightnessctl set 5%-")
  o.bind("XF86AudioMute", "Mute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", { locked = true })
end

-- The layouts layouts.lua saved, which Omarchy's toggles module loads there.
local function saved_layouts()
  local dir = paths.state_home .. "/omarchy/workspace-layouts"
  local files = io.popen("find '" .. dir .. "' -maxdepth 1 -name '*.lua' 2>/dev/null")
  if files then
    for file in files:lines() do
      dofile(file)
    end
    files:close()
  end
end

-- What the config requires of Omarchy's. The value a loader returns is the
-- module, and `true` where nothing reads it.
local function module(name, load)
  package.preload["default.hypr." .. name] = load
end
module("paths", function()
  return paths
end)
module("omarchy", function()
  defaults()
  return true
end)
module("toggles", function()
  saved_layouts()
  return true
end)
module("workspace-modes", function()
  return true
end)
