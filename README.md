# Frosted Glass for Omarchy

A black frosted glass theme: see-through black at 0.6 with blur behind it, across the Omarchy shell, terminals, browsers and [Flea](https://github.com/thisisgm/flea). Text stays solid everywhere except in browsers.

Made for Omarchy 4.6.2 and newer.

![Neovim, btop, a terminal and Flea in Frosted Glass](preview.png)

![The app launcher in Frosted Glass](preview-1.png)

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
4. Installs three shell plugins: the [floating bar](https://github.com/Struki84/omarchy-frosted-glass-floating.bar), with a gap around it and rounded corners, the [OSD](https://github.com/Struki84/omarchy-frosted-glass.osd), because Omarchy's own volume popup is always almost solid black, and the [menu](https://github.com/Struki84/omarchy-frosted-glass.menu), without the dark strips at its edges while you scroll.
5. Sets Bar Background to Opaque, so the bar shows the theme's glass, and Window Opacity to Transparent, because Glassy fades every window, text included.
6. Asks whether to install Flea and make it your file manager. Omarchy's own Files can't have a see-through background.

| Option | Effect |
|---|---|
| `--flea` | Set up Flea without asking |
| `--no-flea` | Leave the file manager alone |
| `--catppuccin` | Use the [Catppuccin variant](https://github.com/Struki84/omarchy-frosted-glass-catppuccin-theme): the same glass, with Catppuccin in the terminal |
| `--opacity 0.7` | Only change the opacity, see below |
| `--undo` | Take out everything above and restore your previous settings |

Blur and transparency are only active while this theme is on. The plugins, the bar and window settings, and Flea stay when you switch themes, and the plugins take the new theme's colors.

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
   | Alacritty | `~/.config/alacritty/alacritty.toml` | `opacity = 0.6` under the existing `[window]`, and `transparent_background_colors = true` under `[colors]` |
   | foot | `~/.config/foot/foot.ini` | `alpha=0.6` and `alpha-mode=all` under `[colors-dark]` |
   | Ghostty | `~/.config/ghostty/config` | `background-opacity = 0.6`, `background-opacity-cells = true` and `gtk-custom-css = /usr/share/omarchy/default/gtk/glass.css` |
   | Kitty | `~/.config/kitty/kitty.conf` | `background_opacity 0.6` |

4. Install the plugins and set the bar and windows:

   ```bash
   omarchy plugin add https://github.com/Struki84/omarchy-frosted-glass-floating.bar --enable
   omarchy plugin add https://github.com/Struki84/omarchy-frosted-glass.osd --enable
   omarchy plugin add https://github.com/Struki84/omarchy-frosted-glass.menu --enable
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

## Change the opacity

One command changes the shell, terminals, browsers and Flea together, from `0` (clear) to `1` (solid):

```bash
bash ~/.config/omarchy/themes/frosted-glass/setup.sh --opacity 0.7
```

It keeps your value when the theme updates. `--opacity default` goes back to the theme's own.

## Change the look

| What | Where |
|---|---|
| Window gaps, border width and corners | `blur.lua` has the theme's values. Your own in `~/.config/hypr/looknfeel.lua` win over them |
| Gap and corners of the bar | `floatGap` and `cornerRadius` under `bar` in `~/.config/omarchy/shell.json` |
| Browser only, for clearer pages | `browser_opacity` in `blur.lua` |
| Blur strength | `size` and `passes` in `blur.lua` |

Run `omarchy theme set frosted-glass` afterwards.

Your own wallpapers go in `~/.config/omarchy/backgrounds/frosted-glass/`.

## Good to know

- **Browsers fade as a whole**, text included, because they can't make only their background see-through. Fullscreen and picture-in-picture video stay solid.
- **Kitty keeps colored backgrounds solid**, such as the status bar in tmux. The other terminals make them see-through too.
- **After an Omarchy update**, run `omarchy plugin update` if the bar or volume popup misbehaves.
- **After an Omarchy update that changes terminal colors**, run `setup.sh` again to refresh the terminal templates.

## Remove

```bash
bash ~/.config/omarchy/themes/frosted-glass/setup.sh --undo
omarchy theme remove frosted-glass
```
