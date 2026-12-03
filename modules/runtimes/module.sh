# shellcheck shell=bash
#@ module: runtimes
#@ title: Node and Python versions
#@ order: 50
#@ default: on
#@ desc: Node LTS via nvm; Python via pyenv (installed if missing)
#@ item: node | on | Node.js LTS through nvm
#@ item: python | on | Python versions through pyenv (profile: python_versions)

run() {
  if has_item node; then
    export NVM_DIR="$HOME/.nvm"
    if [ ! -s "$NVM_DIR/nvm.sh" ]; then
      PROFILE=/dev/null bash -c "$(curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh)"
    fi
    set +u   # nvm.sh isn't `set -u` clean
    # shellcheck disable=SC1091
    . "$NVM_DIR/nvm.sh"
    nvm install --lts >/dev/null && note "node LTS: $(nvm version 'lts/*')"
    nvm alias default >/dev/null 2>&1 || nvm alias default 'lts/*' >/dev/null
    set -u
  fi

  if has_item python; then
    if ! command -v pyenv >/dev/null 2>&1; then
      if command -v brew >/dev/null 2>&1; then
        brew install -q pyenv
      else
        warn "pyenv isn't installed and Homebrew isn't either; skipped Python"
        return 0
      fi
    fi
    local root v versions=() first=""
    root="$(pyenv root)"
    [ -d "$root/plugins/pyenv-virtualenv" ] || git clone -q https://github.com/pyenv/pyenv-virtualenv.git "$root/plugins/pyenv-virtualenv"
    for v in $(profile_get python_versions 3.13); do
      # a prefix like 3.13 means its newest release
      v="$(pyenv latest -k "$v" 2>/dev/null || echo "$v")"
      pyenv install -s "$v"
      versions+=("$v"); [ -n "$first" ] || first="$v"
    done
    # Only pick a global version on a fresh Mac; never override an existing choice
    if [ "$(pyenv global)" = "system" ] && [ -n "$first" ]; then
      pyenv global "${versions[@]}"
    fi
    note "pyenv global: $(pyenv global | tr '\n' ' ')"
  fi
}
