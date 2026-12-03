#!/bin/bash
# First run on a fresh Mac. Installs the Command Line Tools, Homebrew and gum,
# fetches mac-setup, then opens the interactive setup.
#
#   curl -fsSL https://raw.githubusercontent.com/martimarkov/mac-setup/main/bootstrap.sh | bash
#   curl -fsSL .../bootstrap.sh | bash -s -- --overlay git@github.com:you/dotfiles.git
#
# Arguments are passed on to install.sh. Environment:
#   MAC_SETUP_REPO  git URL of mac-setup (default: the one above; set it for a fork)
#   MAC_SETUP_DIR   where to put it (default: ~/mac-setup)
set -euo pipefail

REPO="${MAC_SETUP_REPO:-https://github.com/martimarkov/mac-setup.git}"
DEST="${MAC_SETUP_DIR:-$HOME/mac-setup}"
say() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

# Piped from curl, stdin is this script; prompts must read the terminal instead
if [ ! -t 0 ] && [ -r /dev/tty ]; then exec </dev/tty; fi

say "Command Line Tools"
if xcode-select -p >/dev/null 2>&1; then
  echo "    already installed"
else
  xcode-select --install >/dev/null 2>&1 || true
  echo "    A dialog asks to install them: click Install. Waiting for it to finish..."
  until xcode-select -p >/dev/null 2>&1; do sleep 5; done
fi

say "Homebrew"
if [ -x /opt/homebrew/bin/brew ] || command -v brew >/dev/null 2>&1; then
  echo "    already installed"
else
  echo "    The Homebrew installer asks for your Mac password."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"

say "gum (for the setup menu)"
if command -v gum >/dev/null 2>&1; then echo "    already installed"; else brew install -q gum; fi

# Run from a clone already? Use it. Otherwise clone or update ~/mac-setup.
here="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
if [ -n "$here" ] && [ -f "$here/install.sh" ] && [ -d "$here/lib" ]; then
  DEST="$here"
elif [ -d "$DEST/.git" ]; then
  say "Updating $DEST"; git -C "$DEST" pull -q --ff-only || echo "    (couldn't update; using what's there)"
else
  say "Getting mac-setup into $DEST"; git clone -q "$REPO" "$DEST"
fi

say "Starting the setup"
exec "$DEST/install.sh" "$@"
