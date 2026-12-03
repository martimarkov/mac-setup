# shellcheck shell=bash
# Interactive picker (gum). Adds tokens to the selection; install.sh shows the
# summary afterwards. GUM can point at a stand-in for tests.

GUM="${GUM:-gum}"

# _menu_choose HEADER OPTS SELECTED OUT: multi-select; OPTS has "label<TAB>value"
# lines, SELECTED holds comma-joined labels. Writes chosen values to OUT.
_menu_choose() {
  local height
  height=$(( $(wc -l < "$2") + 2 )); [ "$height" -gt 24 ] && height=24
  "$GUM" choose --no-limit --height "$height" --header "$1" \
    --label-delimiter="$(printf '\t')" --selected="$(cat "$3")" < "$2" > "$4"
}

# _menu_containers G|M HEADER: tick package groups (G) or setup steps (M).
_menu_containers() {
  local kind="$1" opts="$MS_TMP/menu.opts" sel="$MS_TMP/menu.sel" out="$MS_TMP/menu.out"
  : > "$opts"; : > "$sel"
  if [ "$kind" = G ]; then
    # label: "Title (count)   first few item names"; two passes since items follow their group
    awk -F'\t' -v opts="$opts" -v sel="$sel" '
      function clean(s) { gsub(/[,\t]/, " ", s); return s }
      NR == FNR { if ($1 == "I" && $4 != "tap" && cnt[$2] < 4) ex[$2] = ex[$2] (cnt[$2]++ ? " " : "") $3; next }
      $1 == "G" { label = sprintf("%-34s %s", clean($3) " (" $7 ")", clean(ex[$2]))
                  print label "\t" $2 > opts; if ($5 != "off") s = s (s == "" ? "" : ",") label }
      END { printf "%s", s > sel }' "$MS_RESOLVED" "$MS_RESOLVED"
  else
    awk -F'\t' -v opts="$opts" -v sel="$sel" '
      function clean(s) { gsub(/[,\t]/, " ", s); return s }
      $1 == "M" { label = sprintf("%-34s %s", clean($3), clean($4))
                  if ($5 ~ /sudo/) label = label "  [asks for your password]"
                  print label "\t" $2 > opts; if ($7 != "off") s = s (s == "" ? "" : ",") label }
      END { printf "%s", s > sel }' "$MS_RESOLVED"
  fi
  [ -s "$opts" ] || return 0
  _menu_choose "$2" "$opts" "$sel" "$out" || return 1
  awk -F'\t' -v kind="$kind" 'NR == FNR { chosen[$0] = 1; next }
    $1 == kind { st = (kind == "G") ? $5 : $7
                 if (($2 in chosen) && st == "off") print "+" $2
                 else if (!($2 in chosen) && st != "off") print "-" $2 }' "$out" "$MS_RESOLVED" >> "$MS_TOKENS"
  sel_resolve
}

# _menu_items G|M HEADER: offer to fine-tune the items of chosen groups/steps.
_menu_items() {
  local kind="$1" opts="$MS_TMP/menu.opts" sel="$MS_TMP/menu.sel" out="$MS_TMP/menu.out" c title
  awk -F'\t' -v kind="$kind" '$1 == kind {
      st = (kind == "G") ? $5 : $7; tot = (kind == "G") ? $7 : $9
      if (st != "off" && tot > 1) { t = $3; gsub(/[,\t]/, " ", t); print t "\t" $2 } }' "$MS_RESOLVED" > "$opts"
  [ -s "$opts" ] || return 0
  : > "$sel"
  _menu_choose "$2" "$opts" "$sel" "$out" || return 1
  while IFS= read -r c; do
    [ -n "$c" ] || continue
    title="$(awk -F'\t' -v c="$c" '($1 == "G" || $1 == "M") && $2 == c { print $3 }' "$MS_RESOLVED")"
    : > "$opts"; : > "$sel"
    awk -F'\t' -v c="$c" -v opts="$opts" -v sel="$sel" '
      function clean(s) { gsub(/[,\t]/, " ", s); return s }
      ($1 == "I" && $2 == c && $4 != "tap") || ($1 == "T" && $2 == c) {
        d = ($1 == "I") ? $5 : $4; on = ($1 == "I") ? $7 : $5
        label = sprintf("%-28s %s", $3, clean(d)); print label "\t" $3 > opts
        if (on == 1) s = s (s == "" ? "" : ",") label }
      END { printf "%s", s > sel }' "$MS_RESOLVED"
    _menu_choose "$title: tick what to keep" "$opts" "$sel" "$MS_TMP/menu.items" || return 1
    awk -F'\t' -v c="$c" 'NR == FNR { chosen[$0] = 1; next }
      ($1 == "I" && $2 == c && $4 != "tap") || ($1 == "T" && $2 == c) {
        on = ($1 == "I") ? $7 : $5; want = ($3 in chosen)
        if (want != on) print (want ? "+" : "-") c "/" $3 }' "$MS_TMP/menu.items" "$MS_RESOLVED" >> "$MS_TOKENS"
  done < "$out"
  sel_resolve
}

menu_run() {
  sel_resolve
  _menu_containers G "Which apps and tools? (space = tick, enter = next)" || return 1
  _menu_items G "Pick any groups to choose single apps from (or just press enter)" || return 1
  _menu_containers M "Which setup steps? (space = tick, enter = next)" || return 1
  _menu_items M "Pick any steps to choose their single settings (or just press enter)" || return 1
}
