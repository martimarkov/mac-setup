# Builds the catalog from package groups (*.Brewfile) and modules (*/module.sh).
# Input: template files first, then overlay files (overlay groups add items to a
# template group of the same name; an overlay module replaces a template module).
# Output (tab-separated), sorted by #@ order:
#   G gid order default title desc
#   I gid iid kind desc line
#   M mid order default title desc needs dir
#   T mid iid default desc
# Vars: root (template dir), ovl (overlay dir, may be empty).

function slug(s,   a, n) {
  n = split(s, a, "/"); s = tolower(a[n])
  gsub(/[^a-z0-9]+/, "-", s); gsub(/^-+|-+$/, "", s)
  return s
}
function trim(s) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s }
function exists(rel) {
  if (ovl != "" && system("test -e \"" ovl "/" rel "\"") == 0) return 1
  return system("test -e \"" root "/" rel "\"") == 0
}

BEGIN { OFS = "\t"; ng = 0; nm = 0 }

FNR == 1 {
  desc = ""
  n = split(FILENAME, p, "/")
  if (FILENAME ~ /\.Brewfile$/) {
    kind = "G"; cur = p[n]; sub(/\.Brewfile$/, "", cur)
    if (!(cur in gseen)) {
      gseen[cur] = 1; glist[++ng] = cur
      gord[cur] = 1000; gdef[cur] = "off"; gtitle[cur] = cur; gdesc[cur] = ""; gni[cur] = 0
    }
  } else {
    kind = "M"; cur = p[n - 1]
    if (!(cur in mseen)) { mseen[cur] = 1; mlist[++nm] = cur }
    # (re)define: an overlay module replaces the template one entirely
    mord[cur] = 1000; mdef[cur] = "off"; mtitle[cur] = cur; mdesc[cur] = ""
    mneeds[cur] = ""; mreq[cur] = ""; mni[cur] = 0
    mdir[cur] = substr(FILENAME, 1, length(FILENAME) - length("/module.sh"))
  }
}

/^#@ / {
  line = substr($0, 4); k = line; sub(/:.*/, "", k); v = line; sub(/^[^:]*:[[:space:]]*/, "", v)
  k = trim(k); v = trim(v)
  if (kind == "G") {
    if (k == "title") gtitle[cur] = v
    else if (k == "order") gord[cur] = v + 0
    else if (k == "default") gdef[cur] = v
    else if (k == "desc") gdesc[cur] = v
  } else {
    if (k == "title") mtitle[cur] = v
    else if (k == "order") mord[cur] = v + 0
    else if (k == "default") mdef[cur] = v
    else if (k == "desc") mdesc[cur] = v
    else if (k == "needs") mneeds[cur] = v
    else if (k == "requires") mreq[cur] = v
    else if (k == "item") {
      split(v, f, "|")
      id = trim(f[1]); d = trim(f[2]); t = trim(f[3])
      mitem[cur, ++mni[cur]] = id; midef[cur, id] = (d == "off" ? "off" : "on"); midesc[cur, id] = t
    }
  }
  next
}

kind == "G" && /^#/ { desc = $0; sub(/^#[[:space:]]*/, "", desc); next }

kind == "G" && /^(tap|brew|cask|mas|npm|vscode|go|cargo|uv) "/ {
  k = $0; sub(/ .*/, "", k)
  name = $0; sub(/^[^"]*"/, "", name); sub(/".*/, "", name)
  id = (k == "tap") ? "tap:" name : slug(name)
  if (!((cur, id) in gihas)) {
    gihas[cur, id] = 1; gitem[cur, ++gni[cur]] = id
    gik[cur, id] = k; gidesc[cur, id] = (desc != "" ? desc : name); giline[cur, id] = $0
  }
  desc = ""; next
}

{ if (kind == "G") desc = "" }

END {
  # insertion sort by order (stable)
  for (i = 2; i <= ng; i++) { x = glist[i]; j = i - 1
    while (j > 0 && gord[glist[j]] > gord[x]) { glist[j + 1] = glist[j]; j-- } glist[j + 1] = x }
  for (i = 2; i <= nm; i++) { x = mlist[i]; j = i - 1
    while (j > 0 && mord[mlist[j]] > mord[x]) { mlist[j + 1] = mlist[j]; j-- } mlist[j + 1] = x }

  for (i = 1; i <= ng; i++) {
    g = glist[i]
    print "G", g, gord[g], gdef[g], gtitle[g], gdesc[g]
    for (j = 1; j <= gni[g]; j++) { id = gitem[g, j]; print "I", g, id, gik[g, id], gidesc[g, id], giline[g, id] }
  }
  for (i = 1; i <= nm; i++) {
    m = mlist[i]
    if (mreq[m] != "" && !exists(mreq[m])) continue
    print "M", m, mord[m], mdef[m], mtitle[m], mdesc[m], mneeds[m], mdir[m]
    for (j = 1; j <= mni[m]; j++) { id = mitem[m, j]; print "T", m, id, midef[m, id], midesc[m, id] }
  }
}
