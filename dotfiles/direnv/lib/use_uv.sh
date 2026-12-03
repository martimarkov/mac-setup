# Usage: use uv
# Ensures .venv exists (uv sync), loads .env, activates venv
use_uv() {
  if [ ! -d .venv ]; then uv sync; fi
  source_env_if_exists .env
  export VIRTUAL_ENV="$(pwd)/.venv"
  PATH_add .venv/bin
}
