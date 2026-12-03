# shellcheck shell=bash
#@ module: direnv
#@ title: direnv helpers
#@ order: 40
#@ default: on
#@ desc: Per-folder environments, with a use_uv helper for Python projects

run() {
  link "$MS_ROOT/dotfiles/direnv/direnvrc" "$HOME/.config/direnv/direnvrc"
  link "$MS_ROOT/dotfiles/direnv/lib" "$HOME/.config/direnv/lib"
}
