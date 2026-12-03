# shellcheck shell=bash
#@ module: keyboard-layouts
#@ title: Custom keyboard layouts
#@ order: 75
#@ default: on
#@ desc: Install the keyboard layouts in your overlay's keyboard/ folder
#@ requires: keyboard

run() {
  local dir bundle name
  dir="$(data_path keyboard)"
  for bundle in "$dir"/*.bundle "$dir"/*.keylayout; do
    [ -e "$bundle" ] || continue
    name="$(basename "$bundle")"
    if [ -e "/Library/Keyboard Layouts/$name" ] || [ -e "$HOME/Library/Keyboard Layouts/$name" ]; then
      note "already installed: $name"
    else
      mkdir -p "$HOME/Library/Keyboard Layouts"
      ditto "$bundle" "$HOME/Library/Keyboard Layouts/$name"
      note "installed $name"
      later "Log out and back in to use the $name keyboard layout"
    fi
  done
}
