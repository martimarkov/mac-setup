# Applies selection tokens to the catalog. Input: catalog file, then a tokens file
# (one token per line). Tokens:
#   name / +name / -name        turn a group or module on/off (resets its items)
#   +name/item / -name/item     turn one item on/off
#   all / none / !reset         everything on / everything off (except default: always)
# Output (tab-separated), in catalog order:
#   G gid title desc state nsel ntotal on
#   I gid iid kind desc line sel
#   M mid title desc needs dir state nsel ntotal on
#   T mid iid desc sel default
#   S <normalized selection spec>
# state is on|off|part. A tap is selected when its group has anything selected.

BEGIN { FS = OFS = "\t" }

NR == FNR {
  if ($1 == "G" || $1 == "M") {
    c = $2; order[++nc] = c; type[c] = $1; always[c] = ($4 == "always"); con[c] = ($4 == "on" || always[c])
    title[c] = $5; cdesc[c] = $6
    if ($1 == "M") { needs[c] = $7; dir[c] = $8 }
    ni[c] = 0
  } else if ($1 == "I" || $1 == "T") {
    c = $2; id = $3; item[c, ++ni[c]] = id; has[c, id] = 1
    if ($1 == "I") { ik[c, id] = $4; idesc[c, id] = $5; iline[c, id] = $6; idef[c, id] = 1 }
    else { ik[c, id] = "tweak"; idef[c, id] = ($4 == "on"); idesc[c, id] = $5 }
  }
  next
}

function reset_items(c,   k, kk) { for (k in ov) { split(k, kk, SUBSEP); if (kk[1] == c) delete ov[k] } }
# "always" groups (core) stay on after a reset; only an explicit -name turns them off
function all_to(v,   i) { for (i = 1; i <= nc; i++) con[order[i]] = v || always[order[i]]; for (k in ov) delete ov[k] }

{
  t = $0; gsub(/^[[:space:]]+|[[:space:]]+$/, "", t)
  if (t == "" || t ~ /^#/) next
  if (t == "!reset" || t == "none") { all_to(0); next }
  if (t == "all") { all_to(1); next }
  s = "+"; name = t
  if (t ~ /^[+-]/) { s = substr(t, 1, 1); name = substr(t, 2) }
  v = (s == "+")
  if (index(name, "/")) {
    c = substr(name, 1, index(name, "/") - 1); id = substr(name, index(name, "/") + 1)
    if (!((c, id) in has)) { print "mac-setup: unknown item \"" name "\" (ignored)" > "/dev/stderr"; next }
    ov[c, id] = v
  } else {
    if (!(name in con)) { print "mac-setup: unknown group or module \"" name "\" (ignored)" > "/dev/stderr"; next }
    con[name] = v; reset_items(name)
  }
}

function sel(c, id) {
  if ((c, id) in ov) return ov[c, id]
  return con[c] && idef[c, id]
}

END {
  spec = ""; anyon = 0
  for (i = 1; i <= nc; i++) {
    c = order[i]; n = 0; tot = 0; tokens = ""
    for (j = 1; j <= ni[c]; j++) {
      id = item[c, j]
      if (ik[c, id] == "tap") continue
      tot++; x = sel(c, id); n += x
      if (x != (con[c] && idef[c, id])) tokens = tokens " " (x ? "+" : "-") c "/" id
    }
    if (tot == 0) state = con[c] ? "on" : "off"
    else {
      # "on" = turned on with its default items; "part" = items changed from that
      atdef = con[c]
      for (j = 1; j <= ni[c]; j++) { id = item[c, j]; if (ik[c, id] != "tap" && sel(c, id) != idef[c, id]) atdef = 0 }
      if (atdef || n == tot) state = "on"
      else if (n == 0) state = "off"
      else state = "part"
    }
    st[c] = state; nsel[c] = n; ntot[c] = tot
    if (con[c] && !always[c]) { spec = spec " " c; anyon = 1 }
    else if (!con[c] && always[c]) spec = spec " -" c
    spec = spec tokens
  }
  for (i = 1; i <= nc; i++) {
    c = order[i]
    if (type[c] == "G") {
      print "G", c, title[c], cdesc[c], st[c], nsel[c], ntot[c], con[c]
      active = con[c] || nsel[c] > 0
      for (j = 1; j <= ni[c]; j++) {
        id = item[c, j]
        print "I", c, id, ik[c, id], idesc[c, id], iline[c, id], (ik[c, id] == "tap" ? active : sel(c, id))
      }
    } else {
      print "M", c, title[c], cdesc[c], needs[c], dir[c], st[c], nsel[c], ntot[c], con[c]
      for (j = 1; j <= ni[c]; j++) { id = item[c, j]; print "T", c, id, idesc[c, id], sel(c, id), idef[c, id] }
    }
  }
  sub(/^ /, "", spec)
  print "S", (anyon ? spec : "none" (spec == "" ? "" : " " spec))
}
