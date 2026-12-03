# shellcheck shell=bash
#@ module: git
#@ title: Git and GitHub CLI
#@ order: 20
#@ default: on
#@ desc: git settings and aliases, your name and email, gh config
#@ item: config | on | Link the shared git config and global ignore file
#@ item: identity | on | Set your git name and email (asks, or MS_GIT_NAME / MS_GIT_EMAIL)
#@ item: gh-config | on | GitHub CLI settings (copied once; gh rewrites it)

run() {
  if has_item config; then
    # An older setup may have linked ~/.gitconfig into a repo; it becomes a plain
    # local file again so `git config --global` never writes into git-tracked files
    if [ -L "$HOME/.gitconfig" ]; then
      case "$(readlink "$HOME/.gitconfig")" in
        "$MS_ROOT"/*|"${MS_OVERLAY:-/nonexistent}"/*)
          rm "$HOME/.gitconfig"; note "replaced the old ~/.gitconfig link with a local file" ;;
      esac
    fi
    link "$MS_ROOT/dotfiles/git/config" "$HOME/.config/git/config"
    link "$MS_ROOT/dotfiles/git/ignore" "$HOME/.config/git/ignore"
    if [ -n "${MS_OVERLAY:-}" ] && [ -f "$MS_OVERLAY/git/config" ]; then
      link "$MS_OVERLAY/git/config" "$HOME/.config/git/config.local"
    fi
  fi

  if has_item identity; then
    local name email
    name="$(git config --global --includes user.name 2>/dev/null || true)"
    email="$(git config --global --includes user.email 2>/dev/null || true)"
    [ -n "$name" ] || name="${MS_GIT_NAME:-$(profile_get git_name)}"
    [ -n "$email" ] || email="${MS_GIT_EMAIL:-$(profile_get git_email)}"
    if { [ -z "$name" ] || [ -z "$email" ]; } && is_tty && command -v gum >/dev/null 2>&1; then
      [ -n "$name" ] || name="$(gum input --header "Your name for git commits" --placeholder "Ada Lovelace")"
      [ -n "$email" ] || email="$(gum input --header "Your email for git commits" --placeholder "ada@example.com")"
    fi
    if [ -n "$name" ] && [ -n "$email" ]; then
      [ "$(git config --global --includes user.name 2>/dev/null)" = "$name" ] || git config --file "$HOME/.gitconfig" user.name "$name"
      [ "$(git config --global --includes user.email 2>/dev/null)" = "$email" ] || git config --file "$HOME/.gitconfig" user.email "$email"
      note "git identity: $name <$email>"
    else
      later "Set your git identity: git config --file ~/.gitconfig user.name \"Your Name\"; git config --file ~/.gitconfig user.email you@example.com"
    fi
  fi

  if has_item gh-config; then
    seed "$(data_path config/gh/config.yml || data_path dotfiles/gh/config.yml)" "$HOME/.config/gh/config.yml"
    command -v gh >/dev/null 2>&1 && ! gh auth status >/dev/null 2>&1 && later "Sign in to GitHub: gh auth login"
  fi
  return 0
}
