-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config. Without
-- Omarchy, without_omarchy.lua fills in for it and its defaults.
local bootstrap = (os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua"
local omarchy = io.open(bootstrap)
if omarchy then
  omarchy:close()
  dofile(bootstrap)
else
  dofile((os.getenv("HOME") or "") .. "/.config/hypr/without_omarchy.lua")
end

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
-- omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false

-- No minimize button on the titlebars: a minimized window goes to a hidden
-- workspace only the dock brings it back from, and I keep the dock hidden and
-- use the scratchpad. Omarchy has no setting for its titlebar buttons, so skip
-- that one as its defaults add them. The plugin isn't there on the first pass;
-- loading it rereads the config, and this sees it then.
if hl.plugin.hyprbars then
  local add_button = hl.plugin.hyprbars.add_button
  hl.plugin.hyprbars.add_button = function(button)
    if button.shape ~= "minimize" then
      return add_button(button)
    end
  end
end

-- Plain workspace numbers instead of Omarchy's block of ten per monitor.
package.preload["default.hypr.monitor-workspaces"] = function()
  return require("hypr.numbering")
end

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- GloView, the Mission Control-style overview (gloview-git from the AUR); its
-- bindings are in bindings.lua. Only where it's installed, so a machine
-- without it still loads the config.
local gloview = io.open("/usr/lib/gloview.so")
if gloview then
  gloview:close()
  hl.plugin.load("/usr/lib/gloview.so")
end

-- hyprfocus (hyprfocus-hyprland-0.57.2-and-up from the AUR) animates the window
-- taking focus; looknfeel.lua sets it up. Also only where it's installed, and it
-- has to be rebuilt after every Hyprland update.
local hyprfocus = io.open("/usr/lib/hyprfocus.so")
if hyprfocus then
  hyprfocus:close()
  hl.plugin.load("/usr/lib/hyprfocus.so")
end

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
-- While Sunshine streams, its prep command (sunshine/set-mode.sh) keeps the
-- stream's headless output mode and the physical monitors being off here, so
-- a config reload doesn't undo them. A physical monitor that comes back on
-- mid-stream anyway gets them again when it's added: one did on reconnecting
-- after a reload, and a reconnect doesn't run the prep command again. The
-- file is checked each time, since "restore" removes it before turning the
-- monitors back on.
local sunshine = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/sunshine-monitors.lua"
local function apply_sunshine_monitors()
  local streaming = io.open(sunshine)
  if streaming then
    streaming:close()
    dofile(sunshine)
  end
end
apply_sunshine_monitors()
hl.on("monitor.added", apply_sunshine_monitors)

-- The bar's full layout only fits the ultrawide, so bar-fit (in the omarchy
-- dotfiles) switches a few widgets to shorter readouts on a narrower monitor
-- and back. Run on every monitor change, and at start for the monitor the
-- session came up on; it does nothing when the bar already fits.
local function fit_bar()
  hl.exec_cmd((os.getenv("HOME") or "") .. "/.local/bin/bar-fit")
end
hl.on("hyprland.start", fit_bar)
hl.on("monitor.added", fit_bar)
hl.on("monitor.removed", fit_bar)
hl.on("monitor.layout_changed", fit_bar)
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.layouts")
require("hypr.workspaces")
require("hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })

-- Opaque windows everywhere: opt every window out of Omarchy's default
-- window opacity (0.985 focused, 0.96 not) and the browsers' 0.985 unfocused.
o.window(".*", { tag = "-default-opacity", opacity = "1 1" })

-- Per-app overrides, one file per app in hypr/apps/, the way Omarchy keeps its
-- own in default/hypr/apps/: every *.lua there is loaded, in name order, after
-- the rest of this config. find -L, since stow links the directory (or, once
-- another package shares it, each file in it) into ~/.config/hypr.
local apps = (os.getenv("HOME") or "") .. "/.config/hypr/apps"
local app_files = io.popen("find -L '" .. apps .. "' -maxdepth 1 -type f -name '*.lua' -printf '%f\\n' 2>/dev/null | sort")
if app_files then
  for file in app_files:lines() do
    require("hypr.apps." .. file:gsub("%.lua$", ""))
  end
  app_files:close()
end

-- The last-session plugin's omarchy-system goes ahead of Omarchy's on PATH, so
-- every logout, reboot and shutdown lets Chrome quit whole first, also the
-- reboot `omarchy update` offers, which skips the menu's rows. After Omarchy's
-- defaults, which put their own bin first on each load; does nothing without
-- the plugin. From `omarchy-last-session hyprland`.
do
  local shim = os.getenv("HOME") .. "/.config/omarchy/plugins/io.github.asmyshlyaev177.last-session/shim"
  local put_first = loadfile(shim .. "/path.lua")
  if put_first then
    put_first(shim)
  end
end
