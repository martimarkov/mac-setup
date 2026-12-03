# shellcheck shell=bash
#@ module: dock
#@ title: Dock layout
#@ order: 90
#@ default: on
#@ desc: Rebuild the Dock from your overlay's dock.txt (sync.sh records it)
#@ requires: dock.txt

run() {
  local layout kind path
  layout="$(data_path dock.txt)"
  if ! command -v dockutil >/dev/null 2>&1; then
    warn "dockutil isn't installed (core group); skipped the Dock"
    return 0
  fi
  dockutil --remove all --no-restart >/dev/null
  while IFS="$(printf '\t')" read -r kind path; do
    case "$kind" in ''|\#*) continue ;; esac
    path="${path/#\~/$HOME}"
    if [ ! -e "$path" ]; then
      note "skip (not installed yet): $path"
      later "Some Dock apps weren't installed yet; re-run: $MS_ROOT/install.sh --only dock"
      continue
    fi
    if [ "$kind" = folder ]; then
      dockutil --add "$path" --section others --view grid --display folder --no-restart >/dev/null
    else
      dockutil --add "$path" --no-restart >/dev/null
    fi
  done < "$layout"
  killall Dock
  note "Dock rebuilt from $layout"
}
