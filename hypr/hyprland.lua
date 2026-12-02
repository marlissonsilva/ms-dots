-- Hyprland 0.57+ modular configuration (Lua)
-- Entry point: loads each domain module in order.

require("modules.env")
require("modules.gpu")
require("modules.monitors")
require("modules.appearance")
require("modules.theme")
require("modules.input")
require("modules.keybindings")
require("modules.window-rules")
require("modules.autostart")
