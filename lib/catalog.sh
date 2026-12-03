# shellcheck shell=bash
# Catalog of what can be installed, and the selection on top of it.
# Needs MS_ROOT (template), optional MS_OVERLAY, and MS_TMP (scratch dir).

MS_CATALOG="$MS_TMP/catalog.tsv"     # what exists
MS_TOKENS="$MS_TMP/tokens.txt"       # selection tokens, applied in order
MS_RESOLVED="$MS_TMP/resolved.tsv"   # catalog + current selection

catalog_build() {
  local f files=()
  for f in "$MS_ROOT"/packages/*.Brewfile; do [ -f "$f" ] && files+=("$f"); done
  if [ -n "${MS_OVERLAY:-}" ]; then
    for f in "$MS_OVERLAY"/packages/*.Brewfile; do [ -f "$f" ] && files+=("$f"); done
  fi
  for f in "$MS_ROOT"/modules/*/module.sh; do [ -f "$f" ] && files+=("$f"); done
  if [ -n "${MS_OVERLAY:-}" ]; then
    for f in "$MS_OVERLAY"/modules/*/module.sh; do [ -f "$f" ] && files+=("$f"); done
  fi
  awk -v root="$MS_ROOT" -v ovl="${MS_OVERLAY:-}" -f "$MS_ROOT/lib/catalog.awk" "${files[@]}" > "$MS_CATALOG"
  : > "$MS_TOKENS"
}

# sel_add SPEC...: add a list of tokens ("a,b -c/d"). A list with any bare name
# (no +/-) replaces the selection; a list of only +/- tokens adjusts it.
sel_add() {
  local t bare=0 toks
  toks="$(printf '%s ' "$@" | tr ',' ' ')"
  set -f
  # shellcheck disable=SC2086
  set -- $toks
  set +f
  [ $# -gt 0 ] || return 0
  for t in "$@"; do case "$t" in +*|-*) ;; *) bare=1 ;; esac; done
  [ "$bare" = 1 ] && echo '!reset' >> "$MS_TOKENS"
  printf '%s\n' "$@" >> "$MS_TOKENS"
}

sel_resolve() { awk -f "$MS_ROOT/lib/resolve.awk" "$MS_CATALOG" "$MS_TOKENS" > "$MS_RESOLVED"; }

# The normalized spec for the current selection (reproduces it exactly).
sel_spec() { awk -F'\t' '$1 == "S" { print $2 }' "$MS_RESOLVED"; }

# Profile "select = ..." lines from the overlay (all of them, joined).
profile_select() {
  [ -n "${MS_OVERLAY:-}" ] && [ -f "$MS_OVERLAY/profile.conf" ] || return 0
  awk -F'=' '/^[[:space:]]*#/ { next }
    { k = $1; gsub(/[[:space:]]/, "", k) }
    k == "select" { sub(/^[^=]*=/, ""); printf "%s ", $0 }' "$MS_OVERLAY/profile.conf"
}

# Brewfile for the selection: taps first, then each group's selected entries.
sel_brewfile() {
  awk -F'\t' '
    $1 == "I" && $7 == 1 {
      if (seen[$6]++) next
      if ($4 == "tap") { taps = taps $6 "\n"; next }
      if ($2 != last) { body = body "\n# --- " title[$2] "\n"; last = $2 }
      if ($5 != "" && index($6, "\"" $5 "\"") == 0) body = body "# " $5 "\n"
      body = body $6 "\n"
    }
    $1 == "G" { title[$2] = $3 }
    END { printf "%s%s", taps, body }' "$MS_RESOLVED"
}

# Modules that will run: "mid|needs|dir|space-separated items" (| is \037), in order.
# Not tab: bash `read` merges empty tab-separated fields, which would shift columns.
sel_modules() {
  awk -F'\t' '
    $1 == "M" { if (m != "") out(); m = $2; needs = $5; dir = $6; on = $10; ntot = $9; items = "" }
    $1 == "T" && $5 == 1 { items = items (items == "" ? "" : " ") $3 }
    function out() { if ((ntot == 0 && on == 1) || items != "") print m "\037" needs "\037" dir "\037" items }
    END { if (m != "") out() }' "$MS_RESOLVED"
}

sel_count_packages() { awk -F'\t' '$1 == "I" && $7 == 1 && $4 != "tap" { n++ } END { print n + 0 }' "$MS_RESOLVED"; }

# Human-readable list. With "items", show every item too.
sel_list() {
  awk -F'\t' -v items="${1:-}" '
    function mark(s) { return s == "on" ? "[x]" : (s == "part" ? "[~]" : "[ ]") }
    $1 == "G" && !hg++ { print "Package groups   ([x] selected, [~] partly, [ ] not)" }
    $1 == "M" && !hm++ { print "\nSetup steps" }
    $1 == "G" { printf "  %s %-18s %-36s %d/%d\n", mark($5), $2, $3, $6, $7 }
    $1 == "M" { n = ($9 > 0) ? sprintf("%d/%d", $8, $9) : ""
                printf "  %s %-18s %-36s %s%s\n", mark($7), $2, $3, n, ($5 != "" ? "  (needs " $5 ")" : "") }
    items != "" && $1 == "I" && $4 != "tap" { printf "        %s %-28s %s\n", ($7 ? "x" : " "), $3, $5 }
    items != "" && $1 == "T" { printf "        %s %-28s %s\n", ($5 ? "x" : " "), $3, $4 }
    $1 == "S" { print "\nSelection: " $2 }' "$MS_RESOLVED"
}

# Machine-readable list (for Claude or scripts): the resolved table with a header.
sel_list_tsv() {
  printf '# G gid title desc state nsel ntotal on | I gid item kind desc brewfile-line selected\n'
  printf '# M module title desc needs dir state nsel ntotal on | T module item desc selected default | S spec\n'
  cat "$MS_RESOLVED"
}
