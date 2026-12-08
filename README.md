# mac-setup

Set up a Mac by picking what you want: apps and tools in about 20 groups (each app can be
unticked), plus setup steps for zsh, git, SSH, Node/Python, Claude Code, macOS settings,
the Dock and more. Your own settings live in a private **overlay** repo on top, so this
one stays generic and shareable.

## Fresh Mac

```bash
curl -fsSL https://raw.githubusercontent.com/martimarkov/mac-setup/main/bootstrap.sh | bash
```

That installs the Command Line Tools, Homebrew and [gum](https://github.com/charmbracelet/gum),
puts this repo in `~/mac-setup`, and opens the picker: tick groups with Space, optionally
open a group to untick single apps, pick the setup steps, confirm. Everything is safe to
re-run; it only installs what's missing and never upgrades what you have.

With your overlay: `curl ... | bash -s -- --overlay git@github.com:you/dotfiles.git`

## With Claude Code

Open `claude` in `~/mac-setup` and say "set up my Mac" (or `/setup`). Claude checks the
Mac, asks which groups and steps you want, shows a dry run, installs, and gives you the
few things only you can do (sudo steps, sign-ins, secrets) as commands to paste. It never
types passwords or asks for tokens.

## Choosing without the menu

```bash
./install.sh --list                        # groups and steps, what's selected
./install.sh --list=items                  # every app and setting
./install.sh --select 'web-dev ai editors -editors/pycharm shell git' --dry-run
./install.sh --select '+security -security/ghidra' --yes   # add to the last selection
./install.sh --only dock,touchid           # just these steps
```

A selection spec lists groups and steps (`web-dev`, `-dock`), and single apps or settings
(`-editors/pycharm`, `+macos-defaults/dark-mode`). If it has any plain name it replaces the
selection; with only `+`/`-` entries it adjusts the last one (saved in
`~/.config/mac-setup/selection`). `core` (Homebrew essentials) is always included.

## Your overlay

Copy `overlay-example/` to a private repo and fill it in: your app groups, a
`profile.conf` with your selection, zsh additions, git identity, SSH hosts, app
preferences, Dock layout, iTerm2 folder, keyboard layouts, Claude Code config and your own
setup steps. Its README lists what goes where.

```bash
./install.sh --overlay ~/dotfiles          # remembered after the first run
./sync.sh                                  # record new apps, the Dock and app settings into it
```

`sync.sh` ticks newly installed apps in `profile.conf`, puts apps the catalog doesn't know
in `packages/unsorted.Brewfile`, and exports the Dock, `prefs/*.plist`, and your Claude
Code and gh settings. Review with `git diff` in the overlay, then commit.

Secrets (API tokens, licence keys) go in `~/.secrets.zsh`, never in a repo; copy that file
to a new Mac yourself.

## Adding groups and steps

- **A group:** `packages/<name>.Brewfile`, a normal Brewfile with a header:
  ```
  #@ group: <name>
  #@ title: Shown in the menu
  #@ order: 50
  #@ default: off
  #@ desc: One line about it
  ```
  A comment line above an entry becomes its description.
- **A step:** `modules/<name>/module.sh` with `#@ module`, `title`, `order`, `default`, `desc`,
  optional `needs: sudo` and `requires: <overlay path>`, any number of
  `#@ item: id | on|off | description` lines, and a `run()` function (helpers in
  `lib/common.sh`; `has_item id` tells whether an item is ticked).

Overlay groups add to template groups of the same name; an overlay step replaces the
template step of the same name.

## What the steps do

| Step | Does |
|---|---|
| shell | Oh My Zsh; links `.zshrc`, `.zshenv`, `.zprofile`; creates `~/.secrets.zsh` |
| git | Shared git config and ignore file, your name/email, gh config |
| ssh | `~/.ssh/config` with Keychain, overlay host aliases, per-Mac key file |
| direnv | direnv helpers (`use uv`) |
| runtimes | Node LTS (nvm), Python (pyenv) |
| claude-code | claude CLI, status line, overlay `CLAUDE.md`/skills/hooks |
| wakatime | API key from `~/.secrets.zsh`, editor plugins, Claude Code plugin and project hook |
| macos-defaults | 48 single settings (Finder, Dock, keyboard, trackpad, apps) |
| auto-updates | macOS and App Store automatic updates (sudo) |
| touchid | Touch ID for `sudo` (sudo) |
| bundled-layouts | Keyboard layouts shipped here, each off until you tick it: Bulgarian New Phonetic, adapted from [osx-new-phonetic](https://github.com/jordanilchev/osx-new-phonetic) (MIT; renamed, own ID, Unicode script group, packaged as a bundle) |
| keyboard-layouts, app-prefs, iterm2-prefs, dock | Only when your overlay has `keyboard/`, `prefs/`, `iterm2/`, `dock.txt` |
