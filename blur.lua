-- Frosted Glass blur for Hyprland. Works with any theme: opaque surfaces look the same.
--
-- Install:
--   cp ~/.config/omarchy/themes/frosted-glass/blur.lua ~/.config/hypr/frosted-glass.lua
--   echo 'require("hypr.frosted-glass")' >> ~/.config/hypr/hyprland.lua

hl.config({
	decoration = {
		blur = {
			enabled = true,
			size = 2,
			passes = 3,
			special = true,
			brightness = 0.70,
			contrast = 0.85,
			ignore_opacity = true,
		},
	},
})

-- Omarchy shell: bar, menu, panels, notifications, OSD, dialogs.
hl.layer_rule({
	match = {
		namespace = "^(omarchy-bar|omarchy-menu|omarchy-notifications|omarchy-osd|omarchy-keyboard-panel|omarchy-emojis|omarchy-clipboard|omarchy-polkit|omarchy-image-selector|omarchy-reminders|omarchy-network-qr|omarchy-fingerprint|omarchy-dock-apps)$",
	},
	blur = true,
	blur_popups = true,
	ignore_alpha = 0.0,
})

-- Omarchy 4.6 dock, without the space around its icons.
hl.layer_rule({
	match = { namespace = "^(omarchy-dock|omarchy-dock-preview)$" },
	blur = true,
	blur_popups = true,
	ignore_alpha = 0.3,
})
