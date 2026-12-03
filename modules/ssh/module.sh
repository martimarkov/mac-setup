# shellcheck shell=bash
#@ module: ssh
#@ title: SSH config
#@ order: 30
#@ default: on
#@ desc: ~/.ssh/config with Keychain, host aliases and a per-Mac key file

run() {
  mkdir -p "$HOME/.ssh/config.d" && chmod 700 "$HOME/.ssh"
  link "$MS_ROOT/dotfiles/ssh/config" "$HOME/.ssh/config"
  if [ -n "${MS_OVERLAY:-}" ] && [ -f "$MS_OVERLAY/ssh/config" ]; then
    link "$MS_OVERLAY/ssh/config" "$HOME/.ssh/config.d/overlay"
  fi
  if [ ! -f "$HOME/.ssh/config.local" ]; then
    cp "$(data_path ssh/config.local.example || data_path dotfiles/ssh/config.local.example)" "$HOME/.ssh/config.local"
    chmod 600 "$HOME/.ssh/config.local"
    note "created ~/.ssh/config.local"
  fi
  if ! ls "$HOME"/.ssh/id_* >/dev/null 2>&1; then
    later "Copy your SSH keys into ~/.ssh (chmod 600 ~/.ssh/id_*) and set which host uses which in ~/.ssh/config.local"
  fi
}
