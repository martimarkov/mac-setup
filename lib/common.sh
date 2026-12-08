# shellcheck shell=bash
# Helpers shared by install.sh, sync.sh and modules. Works with macOS's /bin/bash 3.2.

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
note() { printf '    %s\n' "$*"; }
warn() { printf '    \033[33m%s\033[0m\n' "$*" >&2; }

is_tty() { [ -t 0 ] && [ -t 1 ]; }

# Something the person has to do themselves; printed at the end of install.sh.
later() {
  if [ -n "${MS_LATER:-}" ]; then printf '%s\n' "$*" >> "$MS_LATER"; else note "Later: $*"; fi
}

# install_layout PATH: copy a keyboard layout (.bundle or .keylayout) into
# ~/Library/Keyboard Layouts unless it's already installed there or system-wide.
install_layout() {
  local src="$1" name
  name="$(basename "$src")"
  if [ -e "/Library/Keyboard Layouts/$name" ] || [ -e "$HOME/Library/Keyboard Layouts/$name" ]; then
    note "already installed: $name"
  else
    mkdir -p "$HOME/Library/Keyboard Layouts"
    ditto "$src" "$HOME/Library/Keyboard Layouts/$name"
    note "installed $name"
    later "Log out and back in, then add the new layout from $name in System Settings > Keyboard > Input Sources"
  fi
}

# data_path REL: the overlay's copy of REL if it has one, else the template's.
# Prints the path and succeeds only if one exists.
data_path() {
  if [ -n "${MS_OVERLAY:-}" ] && [ -e "$MS_OVERLAY/$1" ]; then
    printf '%s\n' "$MS_OVERLAY/$1"
  elif [ -e "$MS_ROOT/$1" ]; then
    printf '%s\n' "$MS_ROOT/$1"
  else
    return 1
  fi
}

# link SRC DEST: symlink DEST -> SRC (absolute), moving anything in the way to a backup.
link() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    return 0
  fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    : "${BACKUP_DIR:=$HOME/.mac-setup-backup/$(date +%Y%m%d-%H%M%S)}"
    mkdir -p "$BACKUP_DIR"
    mv "$dest" "$BACKUP_DIR/"
    note "backed up $dest -> $BACKUP_DIR/"
  fi
  ln -s "$src" "$dest"
  note "linked $dest"
}

# seed SRC DEST: copy SRC to DEST only if DEST doesn't exist (for files apps rewrite).
seed() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [ -e "$dest" ]; then
    note "kept existing $dest"
  else
    cp "$src" "$dest"
    note "copied $dest"
  fi
}

# secret NAME: value of NAME from ~/.secrets.zsh (empty if unset). Never printed.
secret() {
  zsh -c 'source ~/.secrets.zsh 2>/dev/null; print -r -- "${(P)1:-}"' _ "$1"
}

# profile_get KEY [DEFAULT]: a "key = value" setting from the overlay's profile.conf.
profile_get() {
  local v=""
  if [ -n "${MS_OVERLAY:-}" ] && [ -f "$MS_OVERLAY/profile.conf" ]; then
    v="$(awk -v k="$1" -F'=' '
      /^[[:space:]]*#/ { next }
      { key = $1; gsub(/[[:space:]]/, "", key) }
      key == k { sub(/^[^=]*=[[:space:]]*/, ""); sub(/[[:space:]]+$/, ""); val = $0 }
      END { print val }' "$MS_OVERLAY/profile.conf")"
  fi
  printf '%s\n' "${v:-${2:-}}"
}

# has_item ID: whether ID is among this module's selected items (MS_ITEMS).
has_item() {
  case " ${MS_ITEMS:-} " in *" $1 "*) return 0 ;; *) return 1 ;; esac
}
