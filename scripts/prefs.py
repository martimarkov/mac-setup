#!/usr/bin/env python3
"""Save app preferences to the repo and merge them back, leaving out private keys.

  prefs.py export DOMAIN FILE [--drop KEY ...]   # write DOMAIN's prefs to FILE (XML)
  prefs.py merge  DOMAIN FILE                    # merge FILE's keys into DOMAIN
  prefs.py set    DOMAIN KEY.PATH ENV_VAR        # set a (nested) key from an env var

--drop takes key names or prefixes ending in '*'. merge keeps every key that is
already set and not in FILE (licences, device IDs), so it never wipes them.
"""
import argparse
import os
import plistlib
import subprocess
import sys


def read_domain(domain):
    out = subprocess.run(["defaults", "export", domain, "-"], capture_output=True)
    return plistlib.loads(out.stdout) if out.returncode == 0 and out.stdout else {}


def dropped(key, patterns):
    return any(key.startswith(p[:-1]) if p.endswith("*") else key == p for p in patterns)


def export(domain, path, drop):
    prefs = {k: v for k, v in read_domain(domain).items() if not dropped(k, drop)}
    with open(path, "wb") as f:
        plistlib.dump(prefs, f, fmt=plistlib.FMT_XML, sort_keys=True)


def merge(domain, path):
    with open(path, "rb") as f:
        saved = plistlib.load(f)
    prefs = read_domain(domain)
    prefs.update(saved)
    subprocess.run(["defaults", "import", domain, "-"], input=plistlib.dumps(prefs), check=True)


def set_from_env(domain, path, var):
    # Value comes from the environment so secrets never appear in `ps` output
    value = os.environ.get(var)
    if not value:
        return
    prefs = read_domain(domain)
    node = prefs
    *parents, last = path.split(".")
    for key in parents:
        node = node.setdefault(key, {})
    node[last] = value
    subprocess.run(["defaults", "import", domain, "-"], input=plistlib.dumps(prefs), check=True)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("action", choices=["export", "merge", "set"])
    p.add_argument("domain")
    p.add_argument("target", help="FILE for export/merge, KEY.PATH for set")
    p.add_argument("env_var", nargs="?")
    p.add_argument("--drop", nargs="*", default=[])
    a = p.parse_args()
    if a.action == "export":
        export(a.domain, a.target, a.drop)
    elif a.action == "merge":
        merge(a.domain, a.target)
    else:
        set_from_env(a.domain, a.target, a.env_var)


if __name__ == "__main__":
    sys.exit(main())
