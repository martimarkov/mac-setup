# shellcheck shell=bash
#@ module: app-prefs
#@ title: App preferences
#@ order: 80
#@ default: on
#@ desc: Merge saved app settings (overlay prefs/*.plist) into this Mac
#@ requires: prefs

# Each prefs/<domain>.plist is merged into that defaults domain: keys in the file
# win, keys only on this Mac are kept (licences, window positions). sync.sh
# exports them. Quit an app before restoring its settings, or it may write its
# old ones back.
run() {
  local f
  for f in "$(data_path prefs)"/*.plist; do
    [ -f "$f" ] || continue
    python3 -I "$MS_ROOT/scripts/prefs.py" merge "$(basename "$f" .plist)" "$f"
  done
}
