Saved app settings, one file per `defaults` domain:

- `<domain>.plist`: the settings; the App preferences step merges them in, and `sync.sh` exports them.
  Create one with `python3 <mac-setup>/scripts/prefs.py export <domain> prefs/<domain>.plist`.
- `<domain>.drop`: keys to leave out when exporting (licences, window positions), one per line; `Prefix*` works.
- `<domain>.app`: the app's name, if it must be quit before its settings are restored.
