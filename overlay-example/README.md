# My mac-setup overlay

Personal settings layered on top of [mac-setup](https://github.com/martimarkov/mac-setup).
Keep this repo **private**: it holds your app list, hosts and preferences.

    ~/mac-setup/install.sh --overlay <this folder or its git URL>
    ~/mac-setup/sync.sh          # record new apps, the Dock and app settings here

| Path | Used for |
|---|---|
| `profile.conf` | What a fresh Mac gets (`select = ...`), Python versions, git identity |
| `packages/*.Brewfile` | Your own app groups (same format as mac-setup's `packages/`) |
| `zsh/*.zsh` | Shell additions, loaded by mac-setup's `.zshrc` |
| `git/config` | Your git identity and aliases |
| `ssh/config` | Host aliases (keys go in `~/.ssh/config.local`, never in git) |
| `prefs/` | App settings (see `prefs/README.md`) |
| `dock.txt` | Dock layout (`sync.sh` records it) |
| `iterm2/`, `keyboard/` | iTerm2 settings folder, custom keyboard layouts |
| `claude/` | `CLAUDE.md`, `settings.json`, `skills/`, `hooks/` for Claude Code |
| `modules/<step>/module.sh` | Setup steps of your own; same name as a mac-setup step replaces it |
| `secrets.example.zsh` | Names of the secrets you use (values go in `~/.secrets.zsh` only) |
