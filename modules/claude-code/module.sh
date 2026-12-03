# shellcheck shell=bash
#@ module: claude-code
#@ title: Claude Code
#@ order: 60
#@ default: off
#@ desc: The claude CLI, a status line, and your overlay's Claude config
#@ item: cli | on | Install the claude CLI (native installer, updates itself)
#@ item: statusline | on | Status line with folder, branch, model, context and cost
#@ item: overlay-config | on | Link CLAUDE.md, skills and hooks from your overlay; seed settings.json

# settings_set JQ_FILTER: edit ~/.claude/settings.json in place (created if missing)
settings_set() {
  local f="$HOME/.claude/settings.json" tmp
  mkdir -p "$HOME/.claude"; [ -s "$f" ] || echo '{}' > "$f"
  tmp="$(mktemp)"; jq "$1" "$f" > "$tmp" && mv "$tmp" "$f"
}

run() {
  if has_item cli; then
    if [ -x "$HOME/.local/bin/claude" ]; then
      note "claude already installed ($("$HOME/.local/bin/claude" --version 2>/dev/null | head -1))"
    else
      curl -fsSL https://claude.ai/install.sh | bash
    fi
    later "Log in to Claude Code: run claude"
  fi

  # Overlay first, so its settings.json is the seed and the status line only fills a gap
  if has_item overlay-config && [ -n "${MS_OVERLAY:-}" ] && [ -d "$MS_OVERLAY/claude" ]; then
    local c="$MS_OVERLAY/claude" d
    [ -f "$c/CLAUDE.md" ] && link "$c/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
    [ -f "$c/statusline-command.sh" ] && link "$c/statusline-command.sh" "$HOME/.claude/statusline-command.sh"
    [ -f "$c/settings.json" ] && seed "$c/settings.json" "$HOME/.claude/settings.json"
    for d in "$c"/skills/*/; do [ -d "$d" ] && link "${d%/}" "$HOME/.claude/skills/$(basename "$d")"; done
    for d in "$c"/hooks/*; do [ -f "$d" ] && link "$d" "$HOME/.claude/hooks/$(basename "$d")"; done
  fi

  if has_item statusline; then
    [ -e "$HOME/.claude/statusline-command.sh" ] || link "$MS_ROOT/dotfiles/claude/statusline-command.sh" "$HOME/.claude/statusline-command.sh"
    if ! jq -e '.statusLine' "$HOME/.claude/settings.json" >/dev/null 2>&1; then
      # shellcheck disable=SC2016  # $HOME stays literal; Claude Code expands it
      settings_set '.statusLine = {"type": "command", "command": "bash \"$HOME/.claude/statusline-command.sh\""}'
      note "status line turned on in ~/.claude/settings.json"
    fi
    # abtop (AI group) reads rate limits from the status line; the line above feeds it
    if command -v abtop >/dev/null 2>&1 && [ ! -x "$HOME/.claude/abtop-statusline.sh" ]; then
      abtop --setup >/dev/null 2>&1 || true
      note "abtop hook installed"
    fi
  fi
}
