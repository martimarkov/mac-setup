# shellcheck shell=bash
#@ module: iterm2-prefs
#@ title: iTerm2 settings folder
#@ order: 82
#@ default: on
#@ desc: iTerm2 loads and saves its settings in your overlay's iterm2/ folder
#@ requires: iterm2

run() {
  local dir; dir="$(data_path iterm2)"
  defaults write com.googlecode.iterm2 PrefsCustomFolder -string "$dir"
  defaults write com.googlecode.iterm2 LoadPrefsFromCustomFolder -bool true
  # 2 = save changes to the folder automatically
  defaults write com.googlecode.iterm2 NoSyncNeverRemindPrefsChangesLostForFile -bool true
  defaults write com.googlecode.iterm2 NoSyncNeverRemindPrefsChangesLostForFile_selection -int 2
  note "iTerm2 uses $dir"
  pgrep -qx iTerm2 && later "Quit and reopen iTerm2 to load its settings from $dir"
  return 0
}
