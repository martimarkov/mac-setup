# shellcheck shell=bash
#@ module: touchid
#@ title: Touch ID for sudo
#@ order: 85
#@ default: off
#@ desc: Approve sudo in the terminal with your fingerprint (survives macOS updates)
#@ needs: sudo

run() {
  local file=/etc/pam.d/sudo_local
  if grep -qE '^auth[[:space:]]+sufficient[[:space:]]+pam_tid\.so' "$file" 2>/dev/null; then
    note "Touch ID for sudo already on"
    return 0
  fi
  if [ -f "$file.template" ]; then
    # Apple's template ships the line commented out; uncomment it
    sed -E 's/^#(auth[[:space:]]+sufficient[[:space:]]+pam_tid\.so)/\1/' "$file.template" | sudo tee "$file" >/dev/null
  else
    echo 'auth       sufficient     pam_tid.so' | sudo tee -a "$file" >/dev/null
  fi
  note "Touch ID for sudo on (new terminal windows pick it up)"
}
