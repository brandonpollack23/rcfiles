-- Rex Rune is a terminal, but Omarchy's default/hypr/apps/terminals.lua doesn't
-- list it. Without the tag SUPER + C sends it CTRL + C, which interrupts the
-- running program instead of copying.
o.window("dev\\.shuv\\.rex-rune", { tag = "+terminal" })
