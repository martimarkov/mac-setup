#!/bin/bash
# mac-setup: pick and install apps, tools and settings. Safe to re-run.
#
#   ./install.sh                          pick in a menu, then install
#   ./install.sh --select web-dev,ai      install exactly these groups (+ core)
#   ./install.sh --select +security       add to the last selection
#   ./install.sh --list                   show groups, steps and what's selected
#   ./install.sh --dry-run                show what would happen, change nothing
#   ./install.sh --only dock,touchid      run just these setup steps
#
# Options:
#   --select SPEC     groups/steps to use: "name", "-name", "name/item", "-name/item",
#                     comma or space separated. A SPEC with any plain name replaces
#                     the selection; one with only +/- entries adjusts it.
#   --overlay PATH|URL  your private overlay (a folder or a git URL to clone);
#                     remembered for next time. --overlay none forgets it.
#   --profile FILE    read "select = ..." lines from FILE
#   --fresh           ignore the saved selection (start from defaults/profile)
#   --list[=items|tsv]  list (items: every app and setting; tsv: for scripts)
#   --only STEPS      run only these setup steps (no Homebrew)
#   --dry-run         print the Brewfile and steps, change nothing
#   --yes, -y         no menu, no confirmation (for scripts and Claude)
#   --skip-brew       skip Homebrew packages, run only setup steps
set -euo pipefail

MS_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_DIR="$HOME/.config/mac-setup"
MS_OVERLAY=""
MS_TMP="$(mktemp -d)"; trap 'rm -rf "$MS_TMP"' EXIT
MS_LATER="$MS_TMP/later.txt"; : > "$MS_LATER"
export MS_ROOT MS_OVERLAY MS_TMP MS_LATER

# shellcheck source=lib/common.sh
. "$MS_ROOT/lib/common.sh"
# shellcheck source=lib/catalog.sh
. "$MS_ROOT/lib/catalog.sh"
# shellcheck source=lib/menu.sh
. "$MS_ROOT/lib/menu.sh"

SELECTS=() ONLY="" LIST="" DRY_RUN=0 YES=0 FRESH=0 SKIP_BREW=0 OVERLAY_ARG="" PROFILE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --select) SELECTS+=("$2"); shift ;;
    --select=*) SELECTS+=("${1#*=}") ;;
    --overlay) OVERLAY_ARG="$2"; shift ;;
    --overlay=*) OVERLAY_ARG="${1#*=}" ;;
    --profile) PROFILE="$2"; shift ;;
    --profile=*) PROFILE="${1#*=}" ;;
    --only) ONLY="$2"; shift ;;
    --only=*) ONLY="${1#*=}" ;;
    --list) LIST=groups ;;
    --list=*) LIST="${1#*=}" ;;
    --dry-run) DRY_RUN=1 ;;
    --yes|-y) YES=1 ;;
    --fresh) FRESH=1 ;;
    --skip-brew) SKIP_BREW=1 ;;
    --skip-*) SELECTS+=("-${1#--skip-}") ;;   # old flags: --skip-dock etc.
    -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1 (see --help)" >&2; exit 1 ;;
  esac
  shift
done

# --- Overlay ------------------------------------------------------------------
if [ "$OVERLAY_ARG" = none ]; then
  # Like remembering one, forgetting the overlay only happens on a real run
  if [ "$DRY_RUN" = 0 ] && [ -z "$LIST" ]; then rm -f "$STATE_DIR/overlay-path"; fi
elif [ -n "$OVERLAY_ARG" ]; then
  case "$OVERLAY_ARG" in
    *://*|git@*)
      dest="$STATE_DIR/overlay"
      if [ -d "$dest/.git" ]; then git -C "$dest" pull -q --ff-only || warn "couldn't update $dest"
      else mkdir -p "$STATE_DIR"; git clone -q "$OVERLAY_ARG" "$dest"; fi
      MS_OVERLAY="$dest" ;;
    *) MS_OVERLAY="$(cd "$OVERLAY_ARG" && pwd)" ;;
  esac
  if [ "$DRY_RUN" = 0 ] && [ -z "$LIST" ]; then mkdir -p "$STATE_DIR"; echo "$MS_OVERLAY" > "$STATE_DIR/overlay-path"; fi
elif [ -f "$STATE_DIR/overlay-path" ]; then
  MS_OVERLAY="$(cat "$STATE_DIR/overlay-path")"
  [ -d "$MS_OVERLAY" ] || { warn "remembered overlay $MS_OVERLAY is gone; continuing without it"; MS_OVERLAY=""; }
fi
export MS_OVERLAY

# --- Selection ----------------------------------------------------------------
catalog_build
if [ "$FRESH" = 0 ] && [ -s "$STATE_DIR/selection" ]; then
  sel_add "$(cat "$STATE_DIR/selection")"
else
  ps="$(profile_select)"; [ -z "$ps" ] || sel_add "$ps"
fi
if [ -n "$PROFILE" ]; then
  sel_add "$(awk -F'=' '/^[[:space:]]*#/ { next }
    { k = $1; gsub(/[[:space:]]/, "", k) } k == "select" { sub(/^[^=]*=/, ""); printf "%s ", $0 }' "$PROFILE")"
fi
for s in ${SELECTS[@]+"${SELECTS[@]}"}; do sel_add "$s"; done
if [ -n "$ONLY" ]; then
  # Switch on steps that aren't selected yet. Steps that are keep their ticked
  # settings: "+step" would reset those to the step's defaults.
  sel_resolve
  on_now="$(sel_modules | cut -d"$(printf '\037')" -f1)"
  for m in $(echo "$ONLY" | tr ',' ' '); do
    printf '%s\n' "$on_now" | grep -qx -- "$m" || sel_add "+$m"
  done
fi
sel_resolve

case "$LIST" in
  "") ;;
  tsv) sel_list_tsv; exit 0 ;;
  items) sel_list items; exit 0 ;;
  *) sel_list; exit 0 ;;
esac

# Interactive picker, unless told what to do
if [ ${#SELECTS[@]} -eq 0 ] && [ -z "$ONLY" ] && [ "$YES" = 0 ] && is_tty; then
  if ! command -v gum >/dev/null 2>&1 && command -v brew >/dev/null 2>&1; then
    step "Installing gum for the menu"; brew install -q gum
  fi
  if command -v gum >/dev/null 2>&1; then
    menu_run || { echo "Cancelled."; exit 1; }
  else
    warn "gum isn't available, so there's no menu; using the selection below"
  fi
fi

title_of() { awk -F'\t' -v id="$1" '($1 == "G" || $1 == "M") && $2 == id { print $3; exit }' "$MS_RESOLVED"; }
deferred() {  # needs that only work with a person at the keyboard
  case "$1" in *sudo*|*gui*|*signin*) is_tty && return 1 || return 0 ;; *) return 1 ;; esac
}
modules_to_run() {
  if [ -n "$ONLY" ]; then
    sel_modules | awk -F'\037' -v only=",$(echo "$ONLY" | tr ' ' ',')," 'index(only, "," $1 ",")'
  else
    sel_modules
  fi
}

# --- Summary ------------------------------------------------------------------
step "Plan"
if [ -z "$ONLY" ] && [ "$SKIP_BREW" = 0 ]; then
  note "$(sel_count_packages) apps and tools:"
  awk -F'\t' '$1 == "G" && $6 > 0 { printf "      %-34s %d of %d\n", $3, $6, $7 }' "$MS_RESOLVED"
fi
note "Setup steps:"
while IFS="$(printf '\037')" read -r mid needs _dir items; do
  extra=""; deferred "$needs" && extra="  (left for you: needs ${needs})"
  printf '      %-34s %s%s\n' "$(title_of "$mid")" "$(echo "$items" | wc -w | tr -d ' ') settings" "$extra" | sed 's/ 0 settings//'
done < <(modules_to_run)
note "Repeat this exactly with: $MS_ROOT/install.sh --select '$(sel_spec)'"

if [ "$DRY_RUN" = 1 ]; then
  step "Brewfile (dry run)"; sel_brewfile
  step "Steps with their settings (dry run)"; modules_to_run | awk -F'\037' '{ print "    " $1 ": " $4 }'
  exit 0
fi

if [ "$YES" = 0 ]; then
  if is_tty && command -v gum >/dev/null 2>&1; then
    gum confirm "Install now?" || { echo "Cancelled."; exit 1; }
  elif is_tty; then
    printf 'Install now? [y/N] '; read -r ans; case "$ans" in y|Y|yes) ;; *) echo "Cancelled."; exit 1 ;; esac
  else
    echo "No terminal to confirm in; re-run with --yes." >&2; exit 1
  fi
fi

mkdir -p "$STATE_DIR"
[ -n "$ONLY" ] || sel_spec > "$STATE_DIR/selection"
FAILED=""

# --- Command Line Tools and Homebrew ------------------------------------------
if ! xcode-select -p >/dev/null 2>&1; then
  xcode-select --install || true
  echo "Finish the Command Line Tools install dialog, then run this again." >&2
  exit 1
fi

if [ -z "$ONLY" ] && [ "$SKIP_BREW" = 0 ]; then
  step "Homebrew"
  if ! command -v brew >/dev/null 2>&1 && [ ! -x /opt/homebrew/bin/brew ]; then
    if is_tty; then
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    else
      echo "Homebrew isn't installed and needs your password. Run $MS_ROOT/bootstrap.sh in a terminal first." >&2
      exit 1
    fi
  fi
  eval "$(/opt/homebrew/bin/brew shellenv)"
  sel_brewfile > "$STATE_DIR/Brewfile"
  note "Brewfile for this selection: $STATE_DIR/Brewfile"
  if grep -q '^mas ' "$STATE_DIR/Brewfile"; then
    note "App Store apps need you signed in to the App Store app."
  fi
  # --no-upgrade: install what's missing, leave installed versions alone
  if ! brew bundle install --no-upgrade --file="$STATE_DIR/Brewfile"; then
    warn "Some packages failed; the rest are installed. Re-run later to retry them."
    FAILED="$FAILED brew"
  fi
else
  [ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# --- Setup steps --------------------------------------------------------------
# The step list comes in on fd 3, so a step that reads input gets the terminal (or nothing)
while IFS="$(printf '\037')" read -r mid needs dir items <&3; do
  if deferred "$needs"; then
    later "$(title_of "$mid") needs you at the keyboard ($needs): $MS_ROOT/install.sh --only $mid"
    continue
  fi
  step "$(title_of "$mid")"
  if is_tty; then step_in=/dev/stdin; else step_in=/dev/null; fi
  if ! ( MS_ITEMS="$items"; export MS_ITEMS; set -euo pipefail
         # shellcheck source=/dev/null
         . "$dir/module.sh"; run ) < "$step_in"; then
    warn "$mid failed; the other steps carried on"
    FAILED="$FAILED $mid"
  fi
done 3< <(modules_to_run)

# --- Done ---------------------------------------------------------------------
if [ -s "$MS_LATER" ]; then
  step "Left for you"
  awk '!seen[$0]++ { print "    - " $0 }' "$MS_LATER"
fi
if [ -n "$FAILED" ]; then
  step "Finished with problems in:$FAILED"
  exit 1
fi
step "Done. Open a new terminal tab to load the new shell setup."
