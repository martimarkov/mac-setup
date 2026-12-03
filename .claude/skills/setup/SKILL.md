---
name: setup
description: Guide someone through setting up their Mac with mac-setup - check the Mac, ask which app groups and setup steps they want, show a dry run, install with install.sh, and hand over the steps only they can do. Use when someone wants to set up, restore, or add apps/settings to a Mac with this repo, or types /setup.
---

# Set up a Mac with mac-setup

You run `install.sh` with flags on the person's behalf; they make the choices. Work from
the repo root. Read `CLAUDE.md` first if you haven't: its hard rules (no sudo, no
passwords, no sign-ins, no secrets in chat) apply throughout.

## 1. Check the Mac

Run these and keep the answers:

```bash
sw_vers -productVersion; uname -m
xcode-select -p >/dev/null 2>&1 && echo clt=yes || echo clt=no
command -v brew >/dev/null 2>&1 || [ -x /opt/homebrew/bin/brew ] && echo brew=yes || echo brew=no
cat ~/.config/mac-setup/overlay-path 2>/dev/null; cat ~/.config/mac-setup/selection 2>/dev/null
```

- No Command Line Tools or no Homebrew: ask them to open Terminal and run
  `<repo>/bootstrap.sh` (it asks for their password and shows a dialog). Wait for them to
  say it finished. Don't try to install Homebrew yourself: it needs their password, and
  auto mode may block `curl | bash` anyway.
- A saved selection means this Mac was set up before: ask whether they want to add to
  it (use `+`/`-` specs) or start over (`--fresh`).

## 2. Overlay

Ask whether they have a private overlay repo (their own settings on top of this one).
- Yes: get its path or git URL and pass `--overlay <it>` on every call below (it's
  remembered after the first real install).
- No: carry on without. After the install, offer to start one from `overlay-example/`
  (see step 7).

## 3. What's available

```bash
./install.sh --list=tsv [--overlay ...]
```

Rows (tab-separated): `G gid title desc state nsel ntotal on`, `I gid item kind desc line selected`,
`M step title desc needs dir state nsel ntotal on`, `T step item desc selected default`, and
one `S spec` row with the current selection. `state` is on / part / off.

## 4. Ask what they want

Use AskUserQuestion with `multiSelect: true`. It allows 4 options per question and 4
questions per call, so:

- Package groups (about 20): split them into themed questions of up to 4 groups each
  (for example Development, Apps, System, Extras), several questions per call. Label =
  group title, description = the group's desc plus a few item names. Pre-recommend groups
  already `on`. `core` is always installed; don't ask about it.
- Then offer per-app trimming for the groups they picked: ask which groups they want to
  look through; for each, show its items (batches of 4) and ask which to drop. Skip this
  if they say the groups are fine as they are.
- Setup steps: ask the same way (shell, git, ssh, direnv, runtimes, claude-code,
  wakatime, macos-defaults, auto-updates, touchid, dock, ...). Mention steps with
  `needs: sudo` will be theirs to run.
- macOS settings (`macos-defaults` has ~48 single settings): offer the defaults (items with
  default `on`), or let them go through the list in batches.
- Git identity: ask for the name and email to use for commits, unless
  `git config --global --includes user.email` already has one.

Build one spec from the answers, e.g. `web-dev ai editors -editors/pycharm shell git ssh runtimes macos-defaults +macos-defaults/dark-mode`.
A spec with plain names replaces the selection, so include every group and step they want.

## 5. Dry run, then confirm

```bash
./install.sh --select '<spec>' --dry-run [--overlay ...]
```

Show the plan (counts per group, steps, and anything "left for you") in a short table and
ask them to confirm. Change the spec and re-run the dry run if they adjust anything.

## 6. Install

```bash
MS_GIT_NAME='<name>' MS_GIT_EMAIL='<email>' ./install.sh --select '<spec>' --yes [--overlay ...]
```

Run it in the background (Homebrew installs can take a long time) and wait for it to
finish. App Store apps need them signed in to the App Store app; if those fail, ask them
to sign in and re-run the same command (it skips what's installed).

When it finishes, show the "Left for you" list as ready-to-paste Terminal commands, for
example `./install.sh --only touchid` for sudo steps, filling in `~/.secrets.zsh`,
`gh auth login`, logging in to `claude`, copying SSH keys. If anything failed, show the
error lines and offer to retry just that part (`--only <step>`, or the same `--select`).

## 7. Afterwards

- New terminal tab to load the shell setup; log out and in for keyboard/language changes.
- No overlay yet: offer to create one: copy `overlay-example/` to a folder they choose
  (e.g. `~/dotfiles`), put their spec in its `profile.conf` `select =` line, `git init`,
  and run `./install.sh --overlay <folder> --only shell` to remember it. Only create a
  GitHub repo or push if they ask, and make it private.
- Later, `./sync.sh` records new apps, the Dock and app settings into their overlay.
