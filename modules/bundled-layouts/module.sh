# shellcheck shell=bash
#@ module: bundled-layouts
#@ title: Extra keyboard layouts
#@ order: 74
#@ default: off
#@ desc: Keyboard layouts that ship with mac-setup (pick the ones you want)
#@ item: bulgarian-phonetic | off | Bulgarian New Phonetic (Windows 7 style), adapted from Jordan Ilchev's layout

# Each item maps to a file in layouts/; the matching .LICENSE file sits next to it.
#
# bulgarian-phonetic: adapted from github.com/jordanilchev/osx-new-phonetic (MIT).
# The key mappings are unchanged; it's renamed "Bulgarian - New Phonetic", has
# its own layout ID (-6597), uses the Unicode script group (126) and is packaged
# as a .bundle with Ukelele.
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
