# Linked from mac-setup (dotfiles/zsh/.zshenv). Runs for every zsh, including
# non-interactive `zsh -c` from apps.

# Several files prepend the same dirs; keep only the first occurrence of each
typeset -U path PATH fpath

# Here so non-login shells find Homebrew; .zprofile repeats it for login shells
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
export PATH="$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH"

# Non-interactive shells get direnv's environment too (the interactive hook is in .zshrc)
if command -v direnv >/dev/null 2>&1; then
  eval "$(direnv export zsh 2>/dev/null)" || true
fi

# Tokens and other secrets live outside git
[ -f "$HOME/.secrets.zsh" ] && source "$HOME/.secrets.zsh"
