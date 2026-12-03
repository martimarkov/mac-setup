# mac-setup

Sets up a Mac from groups of apps (Homebrew, App Store, npm) and setup steps (shell,
git, SSH, macOS settings, Dock, ...). A person's own settings live in a private
**overlay** repo layered on top; this repo stays generic and public.

## Helping someone set up their Mac

Use the `/setup` skill (`.claude/skills/setup/SKILL.md`) whenever someone wants to set
up, restore, or add to their Mac with this repo. Drive `install.sh` with flags; never
the interactive menu (it needs a real terminal).

Hard rules:
- Never run `sudo`, type passwords, sign in to accounts (App Store, GitHub, Claude), or
  accept licences for the person. Steps that need these are marked `needs: sudo` and are
  listed under "Left for you" when the installer runs without a terminal; hand them over
  as commands to paste into Terminal.
- Never ask for tokens or licence keys in chat. They go in `~/.secrets.zsh`, which the
  person edits themselves.
- Never edit someone's overlay or commit to it without asking.
- Installing Homebrew needs the person's password: if `brew` is missing, ask them to run
  `./bootstrap.sh` in Terminal (it also installs the Command Line Tools and gum).

## Layout

| Path | What |
|---|---|
| `bootstrap.sh` | Fresh Mac: Command Line Tools, Homebrew, gum, clone, then `install.sh` |
| `install.sh` | Picker (gum) or flags; installs a generated Brewfile and runs steps |
| `sync.sh` | Records this Mac into the overlay (new apps, Dock, prefs, Claude/gh settings) |
| `packages/<group>.Brewfile` | One group per file; `#@` header lines describe it |
| `modules/<step>/module.sh` | One setup step: `#@` header, optional `#@ item:` lines, a `run()` function |
| `lib/catalog.awk`, `lib/resolve.awk` | Parse groups/steps; apply a selection spec |
| `lib/catalog.sh`, `lib/menu.sh`, `lib/common.sh` | Selection helpers, gum picker, shared helpers |
| `dotfiles/` | Generic zsh, git, ssh, direnv, gh and Claude status line files the steps link |
| `overlay-example/` | Starting point for someone's own private overlay |

Selection spec (for `--select`, `profile.conf`, saved selection): `name` / `-name` for a
group or step, `group/item` / `-group/item` for one app or setting, `all`, `none`. A spec
with any plain name replaces the selection; one with only `+`/`-` entries adjusts it.
`core` is always on unless `-core` is given.

## Working on this repo

- Scripts run under macOS's `/bin/bash` 3.2: no `declare -A`, `mapfile`, `${x,,}`, or
  `source <(...)`. Don't parse tab-separated lines with `read` when a field can be empty
  (bash merges them); use awk or the `\037` separator like `sel_modules`.
- Check with `shellcheck -x -s bash install.sh sync.sh bootstrap.sh lib/*.sh modules/*/module.sh`
  and `/bin/bash -n` on each.
- Try changes without touching the Mac: `HOME=$(mktemp -d) ./install.sh --dry-run --select ...`
  and `--list=tsv`. Nothing may be written outside that HOME.
- Keep anything personal (names, emails, hosts, IPs, app licences) out of this repo; it
  belongs in an overlay.
