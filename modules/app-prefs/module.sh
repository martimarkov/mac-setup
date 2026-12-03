# shellcheck shell=bash
#@ module: app-prefs
#@ title: App preferences
#@ order: 80
#@ default: on
#@ desc: Merge saved app settings (overlay prefs/*.plist) into this Mac
#@ requires: prefs

# prefs/<domain>.plist   settings for that defaults domain, merged in: keys in the
#                        file win, keys only on this Mac stay (licences, windows)
# prefs/<domain>.drop    keys sync.sh leaves out when exporting (one pattern per line)
# prefs/<domain>.app     app name to quit before merging and reopen after, for apps
#                        that would otherwise write their old settings back
run() {
  local f domain app
  for f in "$(data_path prefs)"/*.plist; do
    [ -f "$f" ] || continue
    domain="$(basename "$f" .plist)"; app=""
    [ -f "${f%.plist}.app" ] && app="$(head -1 "${f%.plist}.app")"
    if [ -n "$app" ]; then osascript -e "quit app \"$app\"" >/dev/null 2>&1 || true; fi
    python3 -I "$MS_ROOT/scripts/prefs.py" merge "$domain" "$f"
    if [ -n "$app" ] && [ -d "/Applications/$app.app" ]; then open -a "$app"; fi
  done
  return 0
}
