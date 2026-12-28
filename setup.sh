#!/bin/bash
#
# Sets up everything the Frosted Glass theme can't do by itself. Safe to run again.
#
#   setup.sh                     set up, and ask about Flea
#   setup.sh --flea              set up, and make Flea the file manager without asking
#   setup.sh --no-flea           set up, and leave the file manager alone
#   setup.sh --catppuccin        set up, and use the Catppuccin variant
#   setup.sh --opacity 0.7       only change the opacity, from 0 to 1
#   setup.sh --opacity default   go back to the theme's own opacity
#   setup.sh --undo              take it all out again; the theme stays installed

set -euo pipefail

THEME="frosted-glass"
REPO="https://github.com/Struki84/omarchy-frosted-glass-theme"
THEMES="$HOME/.config/omarchy/themes"
THEME_DIR="$THEMES/$THEME"
VARIANT="frosted-glass-catppuccin"
VARIANT_REPO="https://github.com/Struki84/omarchy-frosted-glass-catppuccin-theme"
BAR="omarchy-frosted-glass-floating.bar"
OSD="omarchy-frosted-glass.osd"
MENU="omarchy-frosted-glass.menu"
PLUGINS="$HOME/.config/omarchy/plugins"
CURRENT_THEME="$HOME/.local/state/omarchy/current/theme.name"
TEMPLATES="$HOME/.config/omarchy/themed"
HYPRLAND="$HOME/.config/hypr/hyprland.lua"
STATE="$HOME/.local/state/$THEME"
OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"

BLUR_LINE='pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/themes/frosted-glass/blur.lua") -- frosted-glass'
COPIED="# frosted-glass: copy of Omarchy's template, rebuilt by setup.sh"
BEGIN="# frosted-glass begin"
END="# frosted-glass end"

# The theme's background_opacity, or fully solid under any other theme.
OPACITY='{{ shell_gradient background_opacity 1.0 }}'

step() { echo "==> $1"; }
warn() { echo "  ⚠ $1" >&2; }
fail() { echo "Error: $1" >&2; exit 1; }

active_theme() { cat "$CURRENT_THEME" 2>/dev/null || true; }

# OPACITY ---------------------------------------------------------------------

# A changed file would block "omarchy theme update". So in a theme installed
# from git, this small git filter hides your opacity from git, and puts it back
# into every file an update brings.
opacity_filter() {
  cat <<'FILTER'
#!/bin/bash
# Added by the Frosted Glass setup.sh --opacity. $1 is clean or smudge.
if [[ $1 == "clean" ]]; then
  opacity=$(git show :colors.toml | sed -nE 's/^background_opacity[[:space:]]*=[[:space:]]*"([0-9.]+)".*/\1/p')
else
  opacity=$(git config filter.frosted-opacity.value)
fi
sed -E \
  -e "s/^(background-alpha[[:space:]]*=[[:space:]]*)[0-9.]+/\1$opacity/" \
  -e "s/^(background_opacity[[:space:]]*=[[:space:]]*\")[0-9.]+/\1$opacity/"
FILTER
}

write_opacity() {
  local dir="$1" value="$2"
  local git_dir="$dir/.git"
  local mode="smudge" file

  [[ -d $git_dir ]] || { warn "$dir isn't installed from git, change its opacity by hand"; return; }
  [[ $value == "default" ]] && mode="clean"

  mkdir -p "$git_dir/info"
  touch "$git_dir/info/attributes"
  sed -i '/ filter=frosted-opacity$/d' "$git_dir/info/attributes"
  opacity_filter >"$git_dir/frosted-opacity"
  git -C "$dir" config filter.frosted-opacity.value "$value"

  for file in colors.toml shell.toml; do
    (cd "$dir" && bash .git/frosted-opacity "$mode" <"$file" >.git/frosted-opacity.out && cat .git/frosted-opacity.out >"$file")
  done
  rm "$git_dir/frosted-opacity.out"

  if [[ $value == "default" ]]; then
    git -C "$dir" config --remove-section filter.frosted-opacity
    rm "$git_dir/frosted-opacity"
    return
  fi
  git -C "$dir" config filter.frosted-opacity.clean "bash .git/frosted-opacity clean"
  git -C "$dir" config filter.frosted-opacity.smudge "bash .git/frosted-opacity smudge"
  printf '%s filter=frosted-opacity\n' colors.toml shell.toml >>"$git_dir/info/attributes"
}

saved_opacity() {
  git -C "$THEME_DIR" config filter.frosted-opacity.value 2>/dev/null || true
}

write_opacity_everywhere() {
  local name
  for name in "$THEME" "$VARIANT"; do
    if [[ -d $THEMES/$name ]]; then
      write_opacity "$THEMES/$name" "$1"
    fi
  done
}

opacity() {
  [[ $NEW_OPACITY =~ ^(default|0|1|[01]?\.[0-9]+)$ && ! $NEW_OPACITY =~ ^1\.0*[1-9] ]] ||
    fail "opacity goes from 0 to 1, for example: --opacity 0.7"
  [[ $NEW_OPACITY != .* ]] || NEW_OPACITY="0$NEW_OPACITY"
  [[ -d $THEME_DIR ]] || fail "$THEME isn't installed yet, run setup.sh first"

  write_opacity_everywhere "$NEW_OPACITY"
  case "$(active_theme)" in
    "$THEME" | "$VARIANT") omarchy theme set "$(active_theme)" ;;
  esac
  echo "Opacity is now $NEW_OPACITY. Reopen Flea and your terminals if they still show the old one."
}

# TERMINALS -------------------------------------------------------------------

template_name() {
  case "$1" in
    alacritty) echo "alacritty.toml" ;;
    foot) echo "foot.ini" ;;
    ghostty) echo "ghostty.conf" ;;
    kitty) echo "kitty.conf" ;;
  esac
}

config_path() {
  case "$1" in
    alacritty) echo "$HOME/.config/alacritty/alacritty.toml" ;;
    foot) echo "$HOME/.config/foot/foot.ini" ;;
    ghostty) echo "$HOME/.config/ghostty/config" ;;
    kitty) echo "$HOME/.config/kitty/kitty.conf" ;;
  esac
}

opacity_pattern() {
  case "$1" in
    alacritty) echo '^[[:space:]]*(window\.)?opacity[[:space:]]*=' ;;
    foot) echo '^[[:space:]]*(colors(-dark)?\.)?alpha[[:space:]]*=' ;;
    ghostty) echo '^[[:space:]]*background-opacity[[:space:]]*=' ;;
    kitty) echo '^[[:space:]]*background_opacity[[:space:]]' ;;
  esac
}

opacity_lines() {
  case "$1" in
    alacritty) printf '[window]\nopacity = %s\n[colors]\ntransparent_background_colors = true\n' "$OPACITY" ;;
    foot) printf '[colors-dark]\nalpha=%s\nalpha-mode=all\n' "$OPACITY" ;;
    ghostty) printf 'background-opacity = %s\nbackground-opacity-cells = true\ngtk-custom-css = %s\n' "$OPACITY" "$OMARCHY_PATH/default/gtk/glass.css" ;;
    kitty) printf 'background_opacity %s\n' "$OPACITY" ;;
  esac
}

remove_block() {
  sed --follow-symlinks -i "/^$BEGIN\$/,/^$END\$/d" "$1"
}

# Omarchy renders templates in ~/.config/omarchy/themed for every theme, also
# for themes installed from git, which can't ship terminal configs themselves.
setup_terminal() {
  local terminal="$1"
  local name template config
  name=$(template_name "$terminal")
  template="$TEMPLATES/$name.tpl"
  config=$(config_path "$terminal")

  if [[ ! -f $template ]] || grep -qxF "$COPIED" "$template"; then
    [[ -f $OMARCHY_PATH/default/themed/$name.tpl ]] || { warn "$terminal: Omarchy has no template for it, skipped"; return; }
    { echo "$COPIED"; cat "$OMARCHY_PATH/default/themed/$name.tpl"; } >"$template"
  else
    remove_block "$template"
    if [[ $terminal == "alacritty" ]] && grep -qE '^[[:space:]]*(\[window\]|window\.)' "$template"; then
      warn "alacritty: your own template already has window settings, so add this to it: opacity = $OPACITY"
      return
    fi
  fi

  # End the last line first, so the block never lands on it.
  [[ -z $(tail -c 1 "$template") ]] || echo >>"$template"
  { echo "$BEGIN"; opacity_lines "$terminal"; echo "$END"; } >>"$template"
  echo "  $terminal: background follows the theme"

  if [[ -f $config ]]; then
    if grep -qE "$(opacity_pattern "$terminal")" "$config"; then
      warn "$terminal: $config sets its own opacity, which wins over the theme. Remove that line."
    fi
    if ! grep -qF "current/theme/$name" "$config"; then
      warn "$terminal: $config doesn't load Omarchy's theme file, so the theme can't reach it."
    fi
  fi
}

undo_terminal() {
  local template
  template="$TEMPLATES/$(template_name "$1").tpl"
  [[ -f $template ]] || return 0

  if grep -qxF "$COPIED" "$template"; then
    rm "$template"
  else
    remove_block "$template"
  fi
}

# OMARCHY SETTINGS ------------------------------------------------------------

save_previous() {
  [[ -f $STATE/$1 ]] && return 0
  mkdir -p "$STATE"
  echo "$2" >"$STATE/$1"
}

restore_previous() {
  [[ -f $STATE/$1 ]] || return 0
  local previous
  previous=$(<"$STATE/$1")
  shift
  "$@" "$previous" >/dev/null || warn "could not restore: $* $previous"
}

# PLUGINS ---------------------------------------------------------------------

# Both take the output of "omarchy plugin list --json".
enabled_bar() {
  jq -r 'first(.[] | select(.enabled and (.kinds | index("bar")))) | .id' <<<"$1"
}

enabled_osd_clone() {
  local manifest id
  for manifest in "$PLUGINS"/*/manifest.json; do
    [[ -f $manifest ]] || continue
    id=$(jq -r 'select(.omarchy.clonedFrom? == "omarchy.osd") | .id' "$manifest" 2>/dev/null) || continue
    [[ -n $id && $id != "$OSD" ]] || continue
    if jq -e --arg id "$id" 'any(.[]; .id == $id and .enabled)' <<<"$1" >/dev/null; then
      echo "$id"
      return
    fi
  done
}

setup_plugin() {
  local id="$1"

  if [[ -d $PLUGINS/$id ]]; then
    omarchy plugin enable "$id" >/dev/null || { warn "could not turn on $id, run: omarchy plugin enable $id"; return; }
  else
    local added="yes"
    omarchy plugin add "https://github.com/Struki84/$id" --enable --yes >/dev/null || added="no"
    if [[ -d $PLUGINS/$id ]]; then
      save_previous "plugin-$id" "installed"
    fi
    [[ $added == "yes" ]] || { warn "could not install or turn on $id, run this again later"; return; }
  fi
  echo "  $id: on"
}

setup_plugins() {
  local list bar clone

  # Both use parts of the shell that came with Omarchy 4.6.2.
  if [[ ! -f $OMARCHY_PATH/shell/Commons/ShellIpc.qml ]]; then
    warn "the floating bar and OSD need Omarchy 4.6.2, run 'omarchy update' and then this again"
    return
  fi
  list=$(omarchy plugin list --json 2>/dev/null) && jq -e 'type == "array"' <<<"$list" >/dev/null 2>&1 || {
    warn "the Omarchy shell isn't running, so the floating bar and OSD were skipped. Run this again from your desktop."
    return
  }

  bar=$(enabled_bar "$list")
  if [[ -n $bar && $bar != "$BAR" ]]; then
    save_previous previous-bar "$bar"
  fi

  # Two OSDs at once would show every popup twice.
  clone=$(enabled_osd_clone "$list")
  if [[ -n $clone ]]; then
    save_previous previous-osd "$clone"
    omarchy plugin disable "$clone" >/dev/null || warn "could not turn off $clone"
  fi

  setup_plugin "$BAR"
  setup_plugin "$OSD"
  setup_plugin "$MENU"
}

undo_plugins() {
  local id
  for id in "$BAR" "$OSD" "$MENU"; do
    if [[ -f $STATE/plugin-$id && -d $PLUGINS/$id ]]; then
      omarchy plugin remove "$id" --yes >/dev/null || warn "could not remove $id, run: omarchy plugin remove $id"
    fi
  done
  restore_previous previous-bar omarchy plugin enable
  restore_previous previous-osd omarchy plugin enable
}

# FLEA ------------------------------------------------------------------------

flea_is_default() {
  [[ $(xdg-mime query default inode/directory 2>/dev/null) == *flea* ]]
}

wants_flea() {
  case "$FLEA" in
    yes) return 0 ;;
    no) return 1 ;;
  esac

  [[ -t 0 ]] || return 1
  local answer
  read -r -p "Install Flea and make it your file manager? Its background can be see-through, Omarchy's Files can't. [y/N] " answer
  [[ $answer =~ ^[Yy] ]]
}

# MAIN ------------------------------------------------------------------------

undo() {
  step "Removing the Frosted Glass setup"
  local terminal
  for terminal in alacritty foot ghostty kitty; do
    undo_terminal "$terminal"
  done

  if [[ -f $HYPRLAND ]]; then
    sed --follow-symlinks -i '/-- frosted-glass$/d' "$HYPRLAND"
  fi

  undo_plugins
  restore_previous bar omarchy bar background
  restore_previous window omarchy hyprland window transparency
  if [[ -f $STATE/flea ]]; then
    flea --default off || warn "could not reset the file manager, run: flea --default off"
  fi
  rm -rf "$STATE"
  if [[ -n $(saved_opacity) ]]; then
    write_opacity_everywhere default
  fi

  # Render the current theme again without the templates.
  omarchy theme set "$(active_theme)"
  echo "Done. To remove the theme too: omarchy theme remove $THEME"
}

setup() {
  # Running this again keeps the variant if you use it.
  local apply="$THEME"
  if [[ $CATPPUCCIN == "yes" || $(active_theme) == "$VARIANT" ]]; then
    apply="$VARIANT"
  fi

  step "Theme"
  if [[ -d $THEME_DIR ]]; then
    echo "  already installed"
  else
    omarchy theme install "$REPO" || fail "could not install the theme from $REPO"
  fi
  [[ -f $THEME_DIR/blur.lua ]] && grep -q '^background_opacity' "$THEME_DIR/colors.toml" ||
    fail "$THEME_DIR is an older version. Remove it with 'omarchy theme remove $THEME' and run this again."

  if [[ $apply == "$VARIANT" && ! -d $THEMES/$VARIANT ]]; then
    omarchy theme install "$VARIANT_REPO" || fail "could not install the Catppuccin variant from $VARIANT_REPO"
    if [[ -n $(saved_opacity) ]]; then
      write_opacity_everywhere "$(saved_opacity)"
    fi
  fi

  step "Terminals"
  mkdir -p "$TEMPLATES"
  local terminal
  for terminal in alacritty foot ghostty kitty; do
    if command -v "$terminal" >/dev/null; then
      setup_terminal "$terminal"
    fi
  done

  step "Blur"
  [[ -f $HYPRLAND ]] || fail "$HYPRLAND not found"
  if grep -vE '^[[:space:]]*--' "$HYPRLAND" | grep -qF "themes/$THEME/blur.lua"; then
    echo "  already loaded"
  else
    [[ -z $(tail -c 1 "$HYPRLAND") ]] || echo >>"$HYPRLAND"
    echo "$BLUR_LINE" >>"$HYPRLAND"
    echo "  added to $HYPRLAND"
  fi

  step "Plugins"
  setup_plugins

  step "Omarchy settings"
  save_previous bar "$(omarchy bar background)"
  save_previous window "$(omarchy hyprland window transparency)"
  omarchy bar background opaque >/dev/null || warn "could not set the bar background"
  omarchy hyprland window transparency transparent || warn "could not set the window opacity"
  echo "  bar uses the theme's background, windows use Transparent"

  step "Applying the theme"
  omarchy theme set "$apply"

  step "File manager"
  if flea_is_default; then
    echo "  Flea is already the default"
  elif wants_flea; then
    if omarchy pkg add flea && flea --default; then
      mkdir -p "$STATE"
      touch "$STATE/flea"
    else
      warn "Flea was not set up, run: omarchy pkg add flea && flea --default"
    fi
  else
    echo "  left alone"
  fi

  echo "Done. Close and reopen your terminals and Flea."
}

FLEA="ask"
CATPPUCCIN="no"
NEW_OPACITY=""
ACTION="setup"
while (( $# > 0 )); do
  case "$1" in
    --flea) FLEA="yes" ;;
    --no-flea) FLEA="no" ;;
    --catppuccin) CATPPUCCIN="yes" ;;
    --opacity)
      (( $# > 1 )) || fail "--opacity needs a value, for example: --opacity 0.7"
      ACTION="opacity"
      NEW_OPACITY="$2"
      shift
      ;;
    --undo) ACTION="undo" ;;
    *) fail "unknown option: $1 (use --flea, --no-flea, --catppuccin, --opacity or --undo)" ;;
  esac
  shift
done

command -v omarchy >/dev/null || fail "this needs Omarchy"
"$ACTION"
