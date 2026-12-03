# shellcheck shell=bash
#@ module: wakatime
#@ title: WakaTime
#@ order: 65
#@ default: off
#@ desc: Coding-time tracking: API key, editor plugins, one project per repo
#@ needs: secret:WAKATIME_API_KEY
#@ item: config | on | Write ~/.wakatime.cfg from WAKATIME_API_KEY in ~/.secrets.zsh
#@ item: editor-plugins | on | WakaTime extension for Cursor and VSCodium (when installed)
#@ item: claude | on | Claude Code plugin, plus a hook that names projects group/repo

run() {
  if has_item config; then
    if [ -f "$HOME/.wakatime.cfg" ]; then
      note "found ~/.wakatime.cfg, leaving it as is"
    else
      local key; key="$(secret WAKATIME_API_KEY)"
      if [ -n "$key" ]; then
        (umask 077; printf '[settings]\napi_key = %s\n' "$key" > "$HOME/.wakatime.cfg")
        note "wrote ~/.wakatime.cfg from ~/.secrets.zsh"
      else
        later "Add WAKATIME_API_KEY to ~/.secrets.zsh (wakatime.com/settings/api-key), then: $MS_ROOT/install.sh --only wakatime"
      fi
    fi
  fi

  if has_item editor-plugins; then
    local cli
    for cli in /Applications/Cursor.app/Contents/Resources/app/bin/cursor \
               /Applications/VSCodium.app/Contents/Resources/app/bin/codium; do
      [ -x "$cli" ] || continue
      if "$cli" --list-extensions 2>/dev/null | grep -qx wakatime.vscode-wakatime; then
        note "$(basename "$cli"): extension already installed"
      else
        "$cli" --install-extension wakatime.vscode-wakatime >/dev/null && note "$(basename "$cli"): installed extension"
      fi
    done
  fi

  if has_item claude; then
    local hook="$HOME/.claude/hooks/wakatime-project.sh" f="$HOME/.claude/settings.json" tmp
    link "$MS_ROOT/modules/wakatime/wakatime-project.sh" "$hook"
    mkdir -p "$HOME/.claude"; [ -s "$f" ] || echo '{}' > "$f"
    tmp="$(mktemp)"
    # Add the plugin and the hook unless they're already there (never duplicates)
    jq --arg cmd 'bash "$HOME/.claude/hooks/wakatime-project.sh"' '
      .extraKnownMarketplaces.wakatime //= {"source": {"source": "git", "url": "https://github.com/wakatime/claude-code-wakatime.git"}}
      | .enabledPlugins["claude-code-wakatime@wakatime"] //= true
      | reduce ("SessionStart", "CwdChanged") as $ev (.;
          if any(.hooks[$ev][]?.hooks[]?; .command == $cmd) then .
          else .hooks[$ev] = ((.hooks[$ev] // []) + [{"hooks": [{"type": "command", "command": $cmd, "timeout": 10}]}]) end)
    ' "$f" > "$tmp" && mv "$tmp" "$f"
    note "Claude Code: wakatime plugin and project hook registered"
  fi
}
