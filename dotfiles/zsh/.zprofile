# Login shells run /etc/zprofile (path_helper) after .zshenv, which moves
# /usr/bin ahead of Homebrew. Re-run this to put Homebrew first again.
eval "$(/opt/homebrew/bin/brew shellenv)"
