# shellcheck shell=bash
# A setup step of your own. Rename the folder, fill in the header and run().
# Helpers from mac-setup's lib/common.sh: note, warn, later, link, seed, data_path,
# secret NAME (reads ~/.secrets.zsh), profile_get KEY, has_item ID.
#@ module: example
#@ title: Example step
#@ order: 95
#@ default: off
#@ desc: Shows how an overlay step looks
#@ item: hello | on | Print a greeting

run() {
  has_item hello && note "Hello from your overlay"
  return 0
}
