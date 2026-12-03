# shellcheck shell=bash
#@ module: auto-updates
#@ title: Automatic updates
#@ order: 72
#@ default: off
#@ desc: Check for, download and install macOS, security and App Store updates
#@ needs: sudo

run() {
  local f=/Library/Preferences/com.apple.SoftwareUpdate k
  for k in AutomaticCheckEnabled AutomaticDownload AutomaticallyInstallMacOSUpdates CriticalUpdateInstall ConfigDataInstall; do
    sudo defaults write "$f" "$k" -bool true
  done
  sudo defaults write /Library/Preferences/com.apple.commerce AutoUpdate -bool true   # App Store apps
  note "automatic updates on"
}
