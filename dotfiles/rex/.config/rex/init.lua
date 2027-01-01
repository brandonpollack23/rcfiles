-- Rex keybindings, mirroring ~/.config/tmux/tmux.conf (prefix Ctrl+A).
-- Apply edits with: rex config reload
-- Keys are written unshifted (US layout): | is shift+\  & is shift+7  $ is shift+4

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
prefix(";", "client.focus_history.reverse", { scope = "pane" }) -- last-pane
prefix("=", "pane.balance")
prefix("shift+e", "pane.balance")
prefix("shift+[", "pane.move", { direction = "left" })  -- {
prefix("shift+]", "pane.move", { direction = "right" }) -- }
prefix("shift+2", "pane.float")        -- @
prefix("t", "pane.return_to_tiles")    -- put a floating pane back
prefix("shift+8", "pane.new_floating") -- *
prefix("shift+t", "pane.rename")

rex.mode("resize", { exclusive = true })
prefix("shift+r", "client.mode.enter", { name = "resize" })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/q", "client.mode.exit")
rex.bind("resize/=", "pane.balance")

for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  prefix(key, "pane.focus", { direction = dir })
  prefix(dir, "pane.focus", { direction = dir })
  rex.bind("ctrl+shift+" .. key, "pane.focus", { direction = dir })

  -- One step per prefix press; prefix R stays in resize mode until Escape
  prefix("alt+" .. key, "pane.resize", { direction = dir, amount = 3 })
  prefix("alt+" .. dir, "pane.resize", { direction = dir, amount = 5 })
  prefix("ctrl+" .. dir, "pane.resize", { direction = dir, amount = 1 })
  rex.bind("resize/" .. key, "pane.resize", { direction = dir, amount = 3 })
  rex.bind("resize/" .. dir, "pane.resize", { direction = dir, amount = 3 })
  rex.bind("resize/shift+" .. key, "pane.resize", { direction = dir, amount = 10 })
end

-- Tabs (tmux windows) -------------------------------------------------------
prefix("c", "client.tab.new")
prefix("n", "client.tab.next")
prefix("p", "client.tab.previous")
prefix(",", "client.tab.rename")
prefix("shift+7", "client.tab.close") -- &
prefix("ctrl+h", "client.tab.move", { direction = "left" })
prefix("ctrl+l", "client.tab.move", { direction = "right" })
for i = 1, 9 do
  prefix(tostring(i), "client.tab.goto", { index = i })
end
rex.bind("ctrl+alt+t", "client.tab.new")
rex.bind("ctrl+alt+[", "client.tab.previous")
rex.bind("ctrl+alt+]", "client.tab.next")
rex.bind("ctrl+alt+shift+[", "client.tab.move", { direction = "left" })
rex.bind("ctrl+alt+shift+]", "client.tab.move", { direction = "right" })

-- Sessions ------------------------------------------------------------------
prefix("s", "session.switch")
prefix("w", "session.switch")
prefix("shift+4", "session.rename")   -- $
prefix("shift+9", "session.previous") -- (
prefix("shift+0", "session.next")     -- )
prefix("shift+l", "client.focus_history.reverse", { scope = "session" }) -- last session

-- Copy mode, paste, scrolling -----------------------------------------------
prefix("[", "pane.copy_mode")
prefix("]", "pane.paste")
rex.bind("ctrl+shift+u", "pane.scroll", { lines = -25 })
rex.bind("ctrl+shift+d", "pane.scroll", { lines = 25 })

-- App -----------------------------------------------------------------------
prefix("shift+;", "client.palette.toggle") -- :
prefix("f", "client.palette.toggle")       -- find-window
prefix("shift+c", "client.settings")
prefix("shift+/", "client.shortcuts") -- ? list-keys
prefix("e", "client.sidebar.activity.toggle")       -- agent sidebar
prefix("shift+a", "client.sidebar.activity.toggle")

-- Rex's own default for Ctrl+K (session switcher) would steal it from the
-- shell and editors. Prefix s does the same job.
rex.unbind("ctrl+k")
