-- Frosted Glass blur, gaps, borders and corners for Hyprland. Active only while the Frosted Glass theme is on.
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

-- Gaps, border width and corners, only where you still have Omarchy's defaults.
-- Your own settings and the gap and corner toggles in Omarchy's menu win.
local function toggled(name)
	local state = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
	local file = io.open(state .. "/omarchy/toggles/hypr/" .. name .. ".lua", "r")
	if file then
		file:close()
	end
	return file ~= nil
end

local function theme_value(key, omarchy_default, value)
	local current = hl.get_config(key)
	if type(current) == "table" then
		current = current.top
	end
	return current == omarchy_default and value or nil
end

hl.config({
	general = {
		gaps_in = theme_value("general.gaps_in", 5, 2),
		gaps_out = theme_value("general.gaps_out", 10, 4),
		border_size = theme_value("general.border_size", 2, 1),
	},
})

if not toggled("corners-sharp") and not toggled("window-no-gaps") then
	hl.config({ decoration = { rounding = theme_value("decoration.rounding", 0, 4) } })
end

-- Omarchy shell: bar, menu, panels, notifications, OSD, dialogs.
hl.layer_rule({
	match = {
		namespace = "^(omarchy-bar|omarchy-menu|omarchy-notifications|omarchy-osd|omarchy-keyboard-panel|omarchy-emojis|omarchy-clipboard|omarchy-polkit|omarchy-image-selector|omarchy-reminders|omarchy-network-qr|omarchy-fingerprint|omarchy-dock-apps|omarchy-ask)$",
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
