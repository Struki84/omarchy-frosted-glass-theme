#!/bin/bash
#
# Sets up everything the Frosted Glass theme can't do by itself. Safe to run again.
#
#   setup.sh                 set up, and ask about Flea
#   setup.sh --flea          set up, and make Flea the file manager without asking
#   setup.sh --no-flea       set up, and leave the file manager alone
#   setup.sh --undo          take it all out again; the theme stays installed

set -euo pipefail

THEME="frosted-glass"
REPO="https://github.com/Struki84/omarchy-frosted-glass-theme"
THEME_DIR="$HOME/.config/omarchy/themes/$THEME"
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
    foot) printf '[colors-dark]\nalpha=%s\nalpha-mode=matching\n' "$OPACITY" ;;
    ghostty) printf 'background-opacity = %s\ngtk-custom-css = %s\n' "$OPACITY" "$OMARCHY_PATH/default/gtk/glass.css" ;;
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

  restore_previous bar omarchy bar background
  restore_previous window omarchy hyprland window transparency
  if [[ -f $STATE/flea ]]; then
    flea --default off || warn "could not reset the file manager, run: flea --default off"
  fi
  rm -rf "$STATE"

  # Render the current theme again without the templates.
  omarchy theme set "$(<"$HOME/.local/state/omarchy/current/theme.name")"
  echo "Done. To remove the theme too: omarchy theme remove $THEME"
}

setup() {
  step "Theme"
  if [[ -d $THEME_DIR ]]; then
    echo "  already installed"
  else
    omarchy theme install "$REPO" || fail "could not install the theme from $REPO"
  fi
  [[ -f $THEME_DIR/blur.lua ]] && grep -q '^background_opacity' "$THEME_DIR/colors.toml" ||
    fail "$THEME_DIR is an older version. Remove it with 'omarchy theme remove $THEME' and run this again."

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

  step "Omarchy settings"
  save_previous bar "$(omarchy bar background)"
  save_previous window "$(omarchy hyprland window transparency)"
  omarchy bar background opaque >/dev/null || warn "could not set the bar background"
  omarchy hyprland window transparency transparent || warn "could not set the window opacity"
  echo "  bar uses the theme's background, windows use Transparent"

  step "Applying the theme"
  omarchy theme set "$THEME"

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
ACTION="setup"
for option in "$@"; do
  case "$option" in
    --flea) FLEA="yes" ;;
    --no-flea) FLEA="no" ;;
    --undo) ACTION="undo" ;;
    *) fail "unknown option: $option (use --flea, --no-flea or --undo)" ;;
  esac
done

command -v omarchy >/dev/null || fail "this needs Omarchy"
"$ACTION"
