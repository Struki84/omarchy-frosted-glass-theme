# Frosted Glass for Omarchy

A black frosted glass theme: see-through black at 0.6 with blur behind it, across the Omarchy shell, terminals, browsers and [Flea](https://github.com/thisisgm/flea). Text stays solid everywhere except in browsers.

Made for Omarchy 4.6 and newer.

## Install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Struki84/omarchy-frosted-glass-theme/HEAD/setup.sh)
```

This installs the theme if you don't have it, then does the parts a theme isn't allowed to do. Afterwards, close and reopen your terminals.

Already installed the theme with `omarchy theme install`? Run the script from its folder:

```bash
bash ~/.config/omarchy/themes/frosted-glass/setup.sh
```

### What the script does

1. Installs the theme with `omarchy theme install`, if it's missing.
2. Makes the background of every installed terminal follow the theme's opacity: Alacritty, foot, Ghostty and Kitty. It adds templates to `~/.config/omarchy/themed/` and doesn't touch your terminal configs.
3. Adds one line to `~/.config/hypr/hyprland.lua` that loads `blur.lua`.
4. Sets Bar Background to Opaque, so the bar shows the theme's glass, and Window Opacity to Transparent, because Glassy fades every window, text included.
5. Asks whether to install Flea and make it your file manager. Omarchy's own Files can't have a see-through background.

| Option | Effect |
|---|---|
| `--flea` | Set up Flea without asking |
| `--no-flea` | Leave the file manager alone |
| `--undo` | Take out everything above and restore your previous settings |

Blur and transparency are only active while this theme is on. The bar and window settings and Flea stay when you switch themes.

> **About `blur.lua`:** Omarchy ignores Lua in themes installed from git, because it runs as code. Step 3 opts you in to this one file, including future changes that come with theme updates. Messages saying `blur.lua` was ignored are expected.

## Install by hand

1. Install the theme. This alone gives you the colors, wallpapers and see-through shell:

   ```bash
   omarchy theme install https://github.com/Struki84/omarchy-frosted-glass-theme
   ```

2. Add this to the end of `~/.config/hypr/hyprland.lua` for the blur and browser transparency:

   ```lua
   pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/themes/frosted-glass/blur.lua")
   ```

3. Set the background opacity in your terminal's config. Set this way, it applies to every theme:

   | Terminal | File | Setting |
   |---|---|---|
   | Alacritty | `~/.config/alacritty/alacritty.toml` | `opacity = 0.6` under the existing `[window]` |
   | foot | `~/.config/foot/foot.ini` | `alpha=0.6` and `alpha-mode=matching` under `[colors-dark]` |
   | Ghostty | `~/.config/ghostty/config` | `background-opacity = 0.6` and `gtk-custom-css = /usr/share/omarchy/default/gtk/glass.css` |
   | Kitty | `~/.config/kitty/kitty.conf` | `background_opacity 0.6` |

4. Set the bar and windows:

   ```bash
   omarchy bar background opaque
   omarchy hyprland window transparency transparent
   ```

5. Optional, for a see-through file manager:

   ```bash
   omarchy pkg add flea
   flea --default
   ```

6. Apply the theme again, then reopen your terminals:

   ```bash
   omarchy theme set frosted-glass
   ```

## Change the look

| What | Where |
|---|---|
| Terminal and browser opacity | `background_opacity` in `colors.toml` |
| Shell and Flea opacity | the `background-alpha` values in `shell.toml` |
| Browser only, for clearer pages | `browser_opacity` in `blur.lua` |
| Blur strength | `size` and `passes` in `blur.lua` |

Run `omarchy theme set frosted-glass` afterwards.

Your own wallpapers go in `~/.config/omarchy/backgrounds/frosted-glass/`.

## Good to know

- **Browsers fade as a whole**, text included, because they can't make only their background see-through. Fullscreen and picture-in-picture video stay solid.
- **The volume popup stays almost solid black.** Its background is fixed in Omarchy.
- **After an Omarchy update that changes terminal colors**, run `setup.sh` again to refresh the terminal templates.

## Remove

```bash
bash ~/.config/omarchy/themes/frosted-glass/setup.sh --undo
omarchy theme remove frosted-glass
```
