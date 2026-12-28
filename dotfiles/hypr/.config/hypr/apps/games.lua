-- Games don't get focus back by asking for it. Omarchy's misc.focus_on_activate
-- lets any window take focus on request, and Wine/Proton games request it as
-- soon as they lose it, so ALT + TAB out of one landed straight back in. The
-- "game" tag comes from Omarchy's default/hypr/apps/games.lua and steam.lua.
o.window({ tag = "game" }, { focus_on_activate = false })
