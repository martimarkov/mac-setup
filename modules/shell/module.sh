# shellcheck shell=bash
#@ module: shell
#@ title: Shell (zsh)
#@ order: 10
#@ default: on
#@ desc: zsh config, Oh My Zsh and a private secrets file
#@ item: oh-my-zsh | on | Install Oh My Zsh
#@ item: zsh-config | on | Link .zshrc, .zshenv and .zprofile (your old ones are backed up)
#@ item: secrets-file | on | Create ~/.secrets.zsh for tokens (never in git)

run() {
  if has_item oh-my-zsh; then
    if [ -d "$HOME/.oh-my-zsh" ]; then
      note "Oh My Zsh already installed"
    else
      RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
    fi
  fi

  if has_item zsh-config; then
    local f
    for f in .zshrc .zshenv .zprofile; do link "$MS_ROOT/dotfiles/zsh/$f" "$HOME/$f"; done
    # Overlay snippets: every zsh/*.zsh in the overlay is sourced by .zshrc
    if [ -n "${MS_OVERLAY:-}" ] && [ -d "$MS_OVERLAY/zsh" ]; then
      for f in "$MS_OVERLAY"/zsh/*.zsh; do
        [ -f "$f" ] && link "$f" "$HOME/.config/zsh/conf.d/$(basename "$f")"
      done
    fi
  fi

  if has_item secrets-file; then
    if [ -f "$HOME/.secrets.zsh" ]; then
      note "kept existing ~/.secrets.zsh"
    else
      cp "$(data_path secrets.example.zsh || data_path dotfiles/secrets.example.zsh)" "$HOME/.secrets.zsh"
      chmod 600 "$HOME/.secrets.zsh"
      note "created ~/.secrets.zsh"
      later "Fill in your tokens in ~/.secrets.zsh, then open a new terminal"
    fi
  fi
}
