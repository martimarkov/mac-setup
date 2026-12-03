# Linked from mac-setup (dotfiles/zsh/.zshrc). Personal additions go in
# ~/.config/zsh/conf.d/*.zsh (your overlay's zsh/ folder is linked there) or
# ~/.zshrc.local, which is loaded last.

# Oh My Zsh
if [ -d "$HOME/.oh-my-zsh" ]; then
  export ZSH="$HOME/.oh-my-zsh"
  ZSH_THEME="${ZSH_THEME:-robbyrussell}"
  plugins=(git)
  command -v uv >/dev/null 2>&1 && plugins+=(uv)
  source "$ZSH/oh-my-zsh.sh"
fi

export PATH="$HOME/.local/bin:$HOME/bin:$PATH"

command -v direnv >/dev/null 2>&1 && eval "$(direnv hook zsh)"

# Python (pyenv)
if command -v pyenv >/dev/null 2>&1; then
  export PYENV_ROOT="$HOME/.pyenv"
  eval "$(pyenv init -)"
  [ -d "$PYENV_ROOT/plugins/pyenv-virtualenv" ] && eval "$(pyenv virtualenv-init -)"
fi

# Node (nvm): sourcing nvm.sh costs over a second, so load it on the first `nvm`
# call. Until then node/npm come from Homebrew.
export NVM_DIR="$HOME/.nvm"
nvm() {
  unset -f nvm
  [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
  [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
  nvm "$@"
}

# uv completions
if command -v uv >/dev/null 2>&1; then
  eval "$(uv generate-shell-completion zsh)"
  eval "$(uvx --generate-shell-completion zsh)"
fi

# Personal snippets (linked from your overlay's zsh/ folder)
for _f in "$HOME/.config/zsh/conf.d/"*.zsh(N); do source "$_f"; done
unset _f

# Machine-local overrides (not in git). Sourced last so they win, including PATH order.
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"
