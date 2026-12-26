-- Frosted Glass blur for Hyprland. Active only while the Frosted Glass theme is on.
--
-- Loaded by one line at the end of ~/.config/hypr/hyprland.lua, which setup.sh adds:
--   pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/themes/frosted-glass/blur.lua")

-- Browsers can't make only their background see-through, so the whole window fades.
-- nil follows the theme's background_opacity. Set a number, such as 0.9, for clearer pages.
local browser_opacity = nil

-- Only this theme's colors.toml has background_opacity, so other themes stop here.
local function theme_opacity()
	local file = io.open(os.getenv("HOME") .. "/.local/state/omarchy/current/theme/colors.toml", "r")
	if not file then
		return nil
	end

	local text = file:read("*a")
	file:close()
	return tonumber(("\n" .. text):match('\n%s*background_opacity%s*=%s*"([%d.]+)"'))
end

local background_opacity = theme_opacity()
if not background_opacity then
	return
end

hl.config({
	decoration = {
		blur = {
			enabled = true,
			size = 5,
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

-- Omarchy dock, without the space around its icons.
hl.layer_rule({
	match = { namespace = "^(omarchy-dock|omarchy-dock-preview)$" },
	blur = true,
	blur_popups = true,
	ignore_alpha = 0.3,
})

-- Terminals draw their own see-through background, so their text stays solid.
o.window({ tag = "terminal" }, { opacity = "1 1 1" })

-- Browsers: focused, unfocused, fullscreen. Fullscreen video stays solid.
local browser_rule =
	string.format("%.2f %.2f 1", browser_opacity or background_opacity, browser_opacity or background_opacity)
o.window({ tag = "chromium-based-browser" }, { opacity = browser_rule })
o.window({ tag = "firefox-based-browser" }, { opacity = browser_rule })

-- Picture-in-picture and Google Meet stay solid.
o.window({ tag = "pip" }, { opacity = "1 1 1" })
o.window({ title = "^Meet - .+" }, { opacity = "1 1 1" })
