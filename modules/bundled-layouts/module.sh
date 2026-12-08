# shellcheck shell=bash
#@ module: bundled-layouts
#@ title: Extra keyboard layouts
#@ order: 74
#@ default: off
#@ desc: Keyboard layouts that ship with mac-setup (pick the ones you want)
#@ item: bulgarian-phonetic | off | Bulgarian New Phonetic (Windows 7 style), by Jordan Ilchev, MIT licence

# Each item maps to a file in layouts/; the matching .LICENSE file sits next to it.
layout_file() {
  case "$1" in
    bulgarian-phonetic) printf '%s\n' "Bulgarian - Keyboard.bundle" ;;
    *) return 1 ;;
  esac
}

run() {
  local it file
  for it in ${MS_ITEMS:-}; do
    file="$(layout_file "$it")" || { warn "no layout file for $it"; continue; }
    install_layout "$MS_ROOT/modules/bundled-layouts/layouts/$file"
  done
}
