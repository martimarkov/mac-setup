#!/bin/bash
# Record this Mac's state in your overlay, so the next Mac gets it:
#   - apps installed with Homebrew/App Store: ticked in profile.conf; ones the
#     catalog doesn't know go to packages/unsorted.Brewfile
#   - the Dock (dock.txt), app settings (prefs/*.plist), Claude and gh settings
# Then review with `git -C <overlay> diff` and commit. Never touches the template.
#
#   ./sync.sh [--overlay PATH]
set -euo pipefail

MS_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_DIR="$HOME/.config/mac-setup"
MS_OVERLAY=""
[ "${1:-}" = --overlay ] && MS_OVERLAY="$(cd "$2" && pwd)"
[ -n "$MS_OVERLAY" ] || MS_OVERLAY="$(cat "$STATE_DIR/overlay-path" 2>/dev/null || true)"
if [ -z "$MS_OVERLAY" ] || [ ! -d "$MS_OVERLAY" ]; then
  echo "No overlay to sync into. Run: $0 --overlay <path to your overlay repo>" >&2; exit 1
fi
MS_TMP="$(mktemp -d)"; trap 'rm -rf "$MS_TMP"' EXIT
export MS_ROOT MS_OVERLAY MS_TMP
# shellcheck source=lib/common.sh
. "$MS_ROOT/lib/common.sh"
# shellcheck source=lib/catalog.sh
. "$MS_ROOT/lib/catalog.sh"
O="$MS_OVERLAY"

base_selection() {
  catalog_build
  if [ -s "$STATE_DIR/selection" ]; then sel_add "$(cat "$STATE_DIR/selection")"
  else local ps; ps="$(profile_select)"; [ -z "$ps" ] || sel_add "$ps"; fi
}

# --- Packages -------------------------------------------------------------------
step "Apps and tools"
dump="$MS_TMP/dump.Brewfile"
MAS_NO_AUTO_INDEX=1 brew bundle dump --force --file="$dump"
# Drop entries listed in the overlay's Brewfile.exclude (and the comment above each)
if [ -f "$O/Brewfile.exclude" ]; then
  awk 'NR == FNR { if ($0 !~ /^#/ && NF) ex[++n] = $0; next }
       /^#/ { buf = buf $0 "\n"; next }
       { for (i = 1; i <= n; i++) if (index($0, ex[i]) == 1) { buf = ""; next }
         printf "%s%s\n", buf, $0; buf = "" }' "$O/Brewfile.exclude" "$dump" > "$dump.kept"
  mv "$dump.kept" "$dump"
fi

base_selection
# Installed entries the catalog knows become +group/item; unknown ones go to unsorted
awk -F'\t' -v tokens="$MS_TMP/new.tokens" -v unknown="$MS_TMP/unknown.Brewfile" '
  function key(line,   k, n) { k = line; sub(/ .*/, "", k); n = line; sub(/^[^"]*"/, "", n); sub(/".*/, "", n); return k " " n }
  NR == FNR { if ($1 == "I") { where[key($6)] = $2 "/" $3 } next }
  /^#/ { desc = $0; next }
  /^(tap|brew|cask|mas|npm|vscode|go|cargo|uv) "/ {
    k = key($0)
    if (k in where) print "+" where[k] > tokens
    else { if (desc != "") print desc > unknown; print $0 > unknown }
    desc = ""; next }
  { desc = "" }' "$MS_CATALOG" "$dump"

if [ -s "$MS_TMP/unknown.Brewfile" ]; then
  u="$O/packages/unsorted.Brewfile"; mkdir -p "$O/packages"
  if [ ! -f "$u" ]; then
    printf '%s\n' "#@ group: unsorted" "#@ title: Unsorted (installed, not in a group yet)" "#@ order: 900" \
      "#@ default: on" "#@ desc: Added by sync.sh. Move entries into a group file when you like." > "$u"
  fi
  # append entries that aren't there yet (with their description line)
  awk 'NR == FNR { if ($0 !~ /^#/) have[$0] = 1; next }
       /^#/ { desc = $0; next }
       !($0 in have) { if (desc != "") print desc; print; n++ } { desc = "" }
       END { if (n) printf "    %d new in packages/unsorted.Brewfile\n", n > "/dev/stderr" }' "$u" "$MS_TMP/unknown.Brewfile" > "$MS_TMP/append.Brewfile"
  cat "$MS_TMP/append.Brewfile" >> "$u"
  base_selection   # rebuild: the unsorted group is part of the catalog now
  sel_add "+unsorted"
fi
[ -s "$MS_TMP/new.tokens" ] && sel_add "$(tr '\n' ' ' < "$MS_TMP/new.tokens")"
sel_resolve
spec="$(sel_spec)"

# Selected but not installed here (hand-installed apps don't show up in the dump either)
missing="$(awk -F'\t' -v dump="$dump" '
  function key(line,   k, n) { k = line; sub(/ .*/, "", k); n = line; sub(/^[^"]*"/, "", n); sub(/".*/, "", n); return k " " n }
  BEGIN { while ((getline l < dump) > 0) if (l ~ /^[a-z]+ "/) have[key(l)] = 1 }
  $1 == "I" && $7 == 1 && $4 != "tap" && !(key($6) in have) { printf "%s/%s ", $2, $3 }' "$MS_RESOLVED")"
[ -z "$missing" ] || note "Selected but not found by brew bundle dump (fine for apps installed by hand): $missing"

# Write the selection back: one select line in profile.conf, and the saved selection
p="$O/profile.conf"; [ -f "$p" ] || echo "# mac-setup profile (sync.sh keeps the select line up to date)" > "$p"
awk -v spec="$spec" '
  /^[[:space:]]*select[[:space:]]*=/ { if (!done) { print "select = " spec; done = 1 } next }
  { print }
  END { if (!done) print "select = " spec }' "$p" > "$p.new" && mv "$p.new" "$p"
mkdir -p "$STATE_DIR"; echo "$spec" > "$STATE_DIR/selection"
note "profile.conf: select = $spec"

# --- Dock -----------------------------------------------------------------------
if command -v dockutil >/dev/null 2>&1; then
  step "Dock"
  dockutil --list | python3 -I -c '
import sys, os, urllib.parse
home = os.path.expanduser("~")
print("# kind<TAB>path, in Dock order. Recorded by mac-setup sync.sh; edit freely.")
for line in sys.stdin:
    cols = line.rstrip("\n").split("\t")
    if len(cols) < 3 or not cols[1].startswith("file://"):
        continue
    path = urllib.parse.unquote(cols[1][len("file://"):]).rstrip("/")
    if "/Cryptexes/App" in path:  # Safari lives in a cryptex; /Applications has a link
        path = "/Applications/" + os.path.basename(path)
    if path.startswith(home + "/"):
        path = "~" + path[len(home):]
    print(("folder" if cols[2] == "persistentOthers" else "app") + "\t" + path)
' > "$O/dock.txt"
  note "dock.txt"
fi

# --- App settings -----------------------------------------------------------------
if [ -d "$O/prefs" ]; then
  step "App settings"
  for f in "$O"/prefs/*.plist; do
    [ -f "$f" ] || continue
    domain="$(basename "$f" .plist)"; drops=()
    if [ -f "$O/prefs/$domain.drop" ]; then
      while IFS= read -r k; do [ -n "$k" ] && drops+=("$k"); done < "$O/prefs/$domain.drop"
    fi
    python3 -I "$MS_ROOT/scripts/prefs.py" export "$domain" "$f" --drop ${drops[@]+"${drops[@]}"}
    note "$domain"
  done
fi

# --- App-managed config -------------------------------------------------------------
step "Claude Code and gh settings"
if [ -f "$O/claude/settings.json" ] && [ -f "$HOME/.claude/settings.json" ]; then
  # autoMode can hold work infrastructure details; it stays on this Mac only
  jq 'del(.autoMode)' "$HOME/.claude/settings.json" > "$O/claude/settings.json"
  note "claude/settings.json (without autoMode)"
fi
if [ -f "$O/config/gh/config.yml" ] && [ -f "$HOME/.config/gh/config.yml" ]; then
  cp "$HOME/.config/gh/config.yml" "$O/config/gh/config.yml"; note "config/gh/config.yml"
fi

if [ -x "$O/sync.local.sh" ]; then step "Overlay's own sync.local.sh"; "$O/sync.local.sh"; fi

step "Secret scan"
if command -v gitleaks >/dev/null 2>&1; then
  gitleaks dir "$O" --no-banner --redact || { echo "gitleaks found something in $O; fix it before committing" >&2; exit 1; }
fi

step "Changes in $O"
git -C "$O" status --short
