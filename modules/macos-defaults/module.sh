# shellcheck shell=bash
#@ module: macos-defaults
#@ title: macOS settings
#@ order: 70
#@ default: on
#@ desc: Finder, Dock, keyboard, trackpad and app tweaks (pick single ones)
#@ item: dark-mode | off | Dark appearance
#@ item: keyboard-navigation | on | Tab moves focus between all controls
#@ item: fast-key-repeat | on | Faster key repeat, e.g. when holding Backspace
#@ item: no-press-and-hold | off | Holding a key repeats it instead of showing accents
#@ item: no-autocorrect | off | No auto-correct or auto-capitalisation
#@ item: no-smart-punctuation | off | No smart quotes, smart dashes or double-space period
#@ item: double-click-zoom | off | Double-clicking a title bar zooms the window
#@ item: reopen-windows | off | Apps reopen their windows when they relaunch
#@ item: list-view-dialogs | on | List view in Open and Save dialogs
#@ item: expanded-dialogs | off | Save and Print dialogs open expanded
#@ item: save-to-disk | off | New documents save to disk, not iCloud
#@ item: no-stage-manager | off | Stage Manager off
#@ item: no-tile-margins | off | No gaps between tiled windows
#@ item: hide-desktop-items | off | Hide items on the desktop
#@ item: group-windows-by-app | off | Mission Control groups windows by app
#@ item: dock-autohide | off | Hide the Dock automatically
#@ item: dock-instant | off | Hidden Dock appears instantly
#@ item: dock-minimize-to-app | on | Minimise windows into their app's icon
#@ item: dock-no-recents | on | No recent apps in the Dock
#@ item: spaces-fixed-order | off | Don't rearrange Spaces by recent use
#@ item: finder-list-view | on | Finder opens folders in list view
#@ item: finder-group-by-kind | off | Finder groups items by kind
#@ item: finder-search-here | on | Finder searches the current folder
#@ item: finder-new-window-recents | off | New Finder windows open Recents
#@ item: folders-first | on | Folders listed before files
#@ item: show-extensions | on | Show all file extensions
#@ item: show-library | on | Show ~/Library in Finder
#@ item: finder-path-bar | off | Finder path bar
#@ item: finder-status-bar | off | Finder status bar (item count, free space)
#@ item: finder-full-path-title | off | Full path in Finder's title bar
#@ item: no-extension-warning | off | No warning when changing a file extension
#@ item: show-hidden-files | off | Show hidden files
#@ item: no-ds-store-network | on | No .DS_Store files on network shares
#@ item: no-ds-store-usb | on | No .DS_Store files on USB drives
#@ item: tap-to-click | on | Tap to click
#@ item: three-finger-drag | off | Three-finger drag (swipes move to four fingers)
#@ item: screenshots-folder | off | Screenshots go to ~/Desktop/Screenshots
#@ item: screenshot-no-shadow | off | No window shadow in screenshots
#@ item: screenshot-no-thumbnail | off | Save screenshots instantly, without the preview
#@ item: screenshot-clicks | off | Show clicks in screen recordings
#@ item: textedit-plain | on | TextEdit opens and saves plain text as UTF-8
#@ item: activity-monitor-all | on | Activity Monitor shows all processes
#@ item: time-machine-quiet | on | Time Machine doesn't offer every new disk
#@ item: no-photos-hotplug | on | Photos doesn't open when you plug in a phone
#@ item: printer-quits | on | Printer app quits when printing is done
#@ item: xcode-build-times | off | Xcode shows build times and indexing progress
#@ item: volume-feedback | off | Play a click when changing the volume
#@ item: lookup-duckduckgo | off | Look Up searches the web with DuckDuckGo

w() { defaults write "$@"; }
trackpads() { local d; for d in com.apple.AppleMultitouchTrackpad com.apple.driver.AppleBluetoothMultitouch.trackpad; do w "$d" "$@"; done; }

tw_dark_mode() { w NSGlobalDomain AppleInterfaceStyle -string Dark; }
tw_keyboard_navigation() { w NSGlobalDomain AppleKeyboardUIMode -int 2; }
tw_fast_key_repeat() {
  w NSGlobalDomain KeyRepeat -int 2          # 30 ms between repeats (default 6 = 90 ms)
  w NSGlobalDomain InitialKeyRepeat -int 15  # 225 ms before repeating (default 25 = 375 ms)
}
tw_no_press_and_hold() { w NSGlobalDomain ApplePressAndHoldEnabled -bool false; }
tw_no_autocorrect() {
  w NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false
  w NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false
}
tw_no_smart_punctuation() {
  w NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
  w NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false
  w NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false
}
tw_double_click_zoom() { w NSGlobalDomain AppleActionOnDoubleClick -string Maximize; }
tw_reopen_windows() { w NSGlobalDomain NSQuitAlwaysKeepsWindows -bool true; }
tw_list_view_dialogs() {
  w NSGlobalDomain NavPanelFileListModeForOpenMode -int 2
  w NSGlobalDomain NavPanelFileListModeForSaveMode -int 2
}
tw_expanded_dialogs() {
  w NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true
  w NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true
  w NSGlobalDomain PMPrintingExpandedStateForPrint -bool true
  w NSGlobalDomain PMPrintingExpandedStateForPrint2 -bool true
}
tw_save_to_disk() { w NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false; }
tw_no_stage_manager() { w com.apple.WindowManager GloballyEnabled -bool false; }
tw_no_tile_margins() { w com.apple.WindowManager EnableTiledWindowMargins -bool false; }
tw_hide_desktop_items() { w com.apple.WindowManager HideDesktop -bool true; }
tw_group_windows_by_app() { w com.apple.WindowManager AppWindowGroupingBehavior -int 1; }
tw_dock_autohide() { w com.apple.dock autohide -bool true; }
tw_dock_instant() {
  w com.apple.dock autohide-delay -float 0
  w com.apple.dock autohide-time-modifier -float 0.2
}
tw_dock_minimize_to_app() { w com.apple.dock minimize-to-application -bool true; }
tw_dock_no_recents() { w com.apple.dock show-recents -bool false; }
tw_spaces_fixed_order() { w com.apple.dock mru-spaces -bool false; }
tw_finder_list_view() { w com.apple.finder FXPreferredViewStyle -string Nlsv; }
tw_finder_group_by_kind() { w com.apple.finder FXPreferredGroupBy -string Kind; }
tw_finder_search_here() { w com.apple.finder FXDefaultSearchScope -string SCcf; }
tw_finder_new_window_recents() { w com.apple.finder NewWindowTarget -string PfAF; }
tw_folders_first() { w com.apple.finder _FXSortFoldersFirst -bool true; }
tw_show_extensions() { w NSGlobalDomain AppleShowAllExtensions -bool true; }
tw_show_library() { chflags nohidden "$HOME/Library"; }
tw_finder_path_bar() { w com.apple.finder ShowPathbar -bool true; }
tw_finder_status_bar() { w com.apple.finder ShowStatusBar -bool true; }
tw_finder_full_path_title() { w com.apple.finder _FXShowPosixPathInTitle -bool true; }
tw_no_extension_warning() { w com.apple.finder FXEnableExtensionChangeWarning -bool false; }
tw_show_hidden_files() { w com.apple.finder AppleShowAllFiles -bool true; }
tw_no_ds_store_network() { w com.apple.desktopservices DSDontWriteNetworkStores -bool true; }
tw_no_ds_store_usb() { w com.apple.desktopservices DSDontWriteUSBStores -bool true; }
tw_tap_to_click() {
  trackpads Clicking -bool true
  defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
}
tw_three_finger_drag() {
  trackpads TrackpadThreeFingerDrag -bool true
  trackpads TrackpadThreeFingerHorizSwipeGesture -int 0
  trackpads TrackpadThreeFingerVertSwipeGesture -int 0
  trackpads TrackpadFourFingerHorizSwipeGesture -int 2
  trackpads TrackpadFourFingerVertSwipeGesture -int 2
}
tw_screenshots_folder() {
  mkdir -p "$HOME/Desktop/Screenshots"
  w com.apple.screencapture location -string "$HOME/Desktop/Screenshots"
}
tw_screenshot_no_shadow() { w com.apple.screencapture disable-shadow -bool true; }
tw_screenshot_no_thumbnail() { w com.apple.screencapture show-thumbnail -bool false; }
tw_screenshot_clicks() { w com.apple.screencapture showsClicks -bool true; }
tw_textedit_plain() {
  w com.apple.TextEdit RichText -int 0
  w com.apple.TextEdit PlainTextEncoding -int 4
  w com.apple.TextEdit PlainTextEncodingForWrite -int 4
}
tw_activity_monitor_all() { w com.apple.ActivityMonitor ShowCategory -int 100; }
tw_time_machine_quiet() { w com.apple.TimeMachine DoNotOfferNewDisksForBackup -bool true; }
tw_no_photos_hotplug() { defaults -currentHost write com.apple.ImageCapture disableHotPlug -bool true; }
tw_printer_quits() { w com.apple.print.PrintingPrefs "Quit When Finished" -bool true; }
tw_xcode_build_times() {
  w com.apple.dt.Xcode ShowBuildOperationDuration -bool true
  w com.apple.dt.Xcode IDEIndexerActivityShowNumericProgress -bool true
}
tw_volume_feedback() { w NSGlobalDomain com.apple.sound.beep.feedback -int 1; }
tw_lookup_duckduckgo() {
  w NSGlobalDomain NSPreferredWebServices \
    '{NSWebServicesProviderWebSearch = {NSDefaultDisplayName = DuckDuckGo; NSProviderIdentifier = "com.duckduckgo";};}'
}

run() {
  local it
  for it in ${MS_ITEMS:-}; do
    "tw_$(printf '%s' "$it" | tr '-' '_')"
  done
  killall Finder Dock SystemUIServer >/dev/null 2>&1 || true
  note "applied: ${MS_ITEMS:-nothing}"
  later "Log out and back in so keyboard and trackpad settings apply"
}
