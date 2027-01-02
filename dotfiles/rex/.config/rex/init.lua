-- Rex keybindings, mirroring ~/.config/tmux/tmux.conf (prefix Ctrl+A). What
-- tmux.conf doesn't rebind keeps tmux's default key, and Rex's own actions
-- get a key behind the same prefix.
-- Apply edits with: rex config reload (prefix r)
-- Keys are written unshifted (US layout): | is shift+\  & is shift+7  $ is shift+4

-- The client provides the actions, and Rex for Mac and Rex Rune (Linux) name
-- some of them differently. Rex for Mac always reads the init.lua on its own
-- Mac, even for a session on another host, so the OS tells which client this
-- file is for. Check a change against both: rex -C <client> actions
local uname = rex.exec({ "uname", "-s" })
local mac = uname ~= nil and uname.stdout:find("Darwin", 1, true) ~= nil

local function prefix(key, action, args)
  rex.bind("ctrl+a>" .. key, action, args)
end

-- Press the prefix twice to send a real Ctrl+A to the program (or an inner tmux)
prefix("ctrl+a", "pane.send_key", { key = "ctrl+a" })

-- Panes ---------------------------------------------------------------------
prefix("shift+\\", "pane.split", { direction = "right" }) -- |
prefix("-", "pane.split", { direction = "down" })
prefix("x", "pane.close")
prefix("z", "pane.zoom")
prefix("o", "pane.focus_next")
prefix("=", "pane.balance")
prefix("shift+e", "pane.balance")
prefix("shift+[", "pane.move", { direction = "left" })  -- {
prefix("shift+]", "pane.move", { direction = "right" }) -- }
prefix("shift+2", "pane.float")        -- @
prefix("shift+8", "pane.new_floating") -- *
prefix("shift+t", "pane.rename")
if mac then
  -- last-pane: back to the pane I was in before, in any tab or session
  prefix(";", "client.navigate.back")
  prefix("shift+1", "pane.move_to_new_tab") -- ! break-pane; Rune can't
else
  prefix(";", "client.focus_history.reverse", { scope = "pane" }) -- last-pane
  prefix("t", "pane.return_to_tiles") -- put a floating pane back
end

rex.mode("resize", { exclusive = true })
prefix("shift+r", "client.mode.enter", { name = "resize" })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/q", "client.mode.exit")
rex.bind("resize/=", "pane.balance")

for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  prefix(key, "pane.focus", { direction = dir })
  prefix(dir, "pane.focus", { direction = dir })
  rex.bind("ctrl+shift+" .. key, "pane.focus", { direction = dir })

  -- tmux repeats these (bind -r) and Rex can't: one step per prefix press, or
  -- prefix R for a resize mode that lasts until Escape
  prefix("alt+" .. key, "pane.resize", { direction = dir, amount = 3 })
  prefix("alt+" .. dir, "pane.resize", { direction = dir, amount = 5 })
  prefix("ctrl+" .. dir, "pane.resize", { direction = dir, amount = 1 })
  rex.bind("resize/" .. key, "pane.resize", { direction = dir, amount = 3 })
  rex.bind("resize/" .. dir, "pane.resize", { direction = dir, amount = 3 })
  rex.bind("resize/alt+" .. key, "pane.resize", { direction = dir, amount = 3 })
  rex.bind("resize/shift+" .. key, "pane.resize", { direction = dir, amount = 10 })
end

-- Tabs (tmux windows) -------------------------------------------------------
prefix("c", "client.tab.new")
prefix("n", "client.tab.next")
prefix("p", "client.tab.previous")
prefix(",", "client.tab.rename")
prefix("shift+7", "client.tab.close") -- &
prefix("ctrl+h", "client.tab.move.backward")
prefix("ctrl+l", "client.tab.move.forward")
for i = 1, 9 do
  prefix(tostring(i), "client.tab.goto", { index = i })
end
rex.bind("ctrl+alt+t", "client.tab.new")
rex.bind("ctrl+alt+[", "client.tab.previous")
rex.bind("ctrl+alt+]", "client.tab.next")
rex.bind("ctrl+alt+shift+[", "client.tab.move.backward")
rex.bind("ctrl+alt+shift+]", "client.tab.move.forward")

-- Sessions ------------------------------------------------------------------
prefix("s", "session.switch")
prefix("w", "session.switch")
prefix("shift+s", "session.new")
prefix("shift+4", "session.rename")   -- $
prefix("shift+9", "session.previous") -- (
prefix("shift+0", "session.next")     -- )
if mac then
  prefix("shift+l", "client.navigate.back") -- last session, as for last-pane
else
  prefix("shift+l", "client.focus_history.reverse", { scope = "session" })
end

-- Copy mode, paste, scrolling -----------------------------------------------
-- Rex's copy mode has vi keys already (mode-keys vi, v to select, y to yank).
prefix("[", mac and "pane.copy_mode.enter" or "pane.copy_mode")
prefix("]", "pane.paste")
prefix("pageup", "client.scroll.page_up")
prefix("/", "client.find.open")
if mac then
  rex.bind("ctrl+shift+u", "client.scroll.pages", { count = -0.5 })
  rex.bind("ctrl+shift+d", "client.scroll.pages", { count = 0.5 })
else
  rex.bind("ctrl+shift+u", "pane.scroll", { lines = -25 })
  rex.bind("ctrl+shift+d", "pane.scroll", { lines = 25 })
end

-- App -----------------------------------------------------------------------
prefix("shift+;", "client.palette.toggle") -- :
prefix("\\", "client.palette.toggle")      -- tmux-menus
prefix("shift+c", "client.settings")       -- customize-mode
prefix("r", "client.config.reload")
prefix("b", "client.sidebar.toggle")
prefix("e", "client.sidebar.activity.toggle")       -- agent sidebar
prefix("shift+a", "client.sidebar.activity.toggle")
if mac then
  prefix("f", "pane.go_to")                  -- find-window
  prefix("shift+/", "client.key_hints.show") -- ? the keys behind the prefix
  prefix("u", "session.undo_close")          -- reopen the pane x closed
else
  prefix("f", "client.palette.toggle")
  prefix("shift+/", "client.shortcuts")
  prefix("u", "client.undo_close")

  -- Rune's own default for Ctrl+K (session switcher) would steal it from the
  -- shell and editors. Prefix s does the same job.
  rex.unbind("ctrl+k")
end
