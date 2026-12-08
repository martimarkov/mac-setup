# shellcheck shell=bash
#@ module: keyboard-layouts
#@ title: Your keyboard layouts
#@ order: 75
#@ default: on
#@ desc: Install the keyboard layouts in your overlay's keyboard/ folder
#@ requires: keyboard

run() {
  local dir layout
  dir="$(data_path keyboard)"
  for layout in "$dir"/*.bundle "$dir"/*.keylayout; do
    [ -e "$layout" ] || continue
    install_layout "$layout"
  done
}
