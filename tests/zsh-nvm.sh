#!/usr/bin/env bash
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export HOME="$scratch/home" ZDOTDIR="$scratch/home"
mkdir -p "$HOME" "$scratch/bin" "$scratch/brew/opt/nvm"
export MOCK_BREW_PREFIX="$scratch/brew" MOCK_BREW_LOG="$scratch/brew.log"

printf '%s\n' 'nvm() { printf "nvm loaded\n"; }' > "$MOCK_BREW_PREFIX/opt/nvm/nvm.sh"
cat <<'MOCK' > "$scratch/bin/brew"
#!/bin/sh
printf '%s\n' "$*" >> "$MOCK_BREW_LOG"
[ "$*" = '--prefix' ] || exit 1
printf '%s\n' "$MOCK_BREW_PREFIX"
MOCK
chmod +x "$scratch/bin/brew"
export PATH="$scratch/bin:/usr/bin:/bin"

load_nvm() {
  # shellcheck disable=SC2016
  /bin/zsh -f -c 'source "$1"; nvm' zsh "$root/.zshrc"
}

# A known prefix loads nvm without launching another brew process.
: > "$MOCK_BREW_LOG"
export HOMEBREW_PREFIX="$MOCK_BREW_PREFIX"
[[ $(load_nvm) == 'nvm loaded' && ! -s "$MOCK_BREW_LOG" ]]

# An editor or non-login shell can inherit brew on PATH without its prefix.
unset HOMEBREW_PREFIX
if [[ $(load_nvm) != 'nvm loaded' || $(<"$MOCK_BREW_LOG") != '--prefix' ]]; then
  printf 'FAIL: zsh did not load nvm for brew on PATH without HOMEBREW_PREFIX\n' >&2
  exit 1
fi

# With neither a prefix nor brew, startup remains silent and nvm stays unavailable.
export PATH=/usr/bin:/bin
# shellcheck disable=SC2016
result=$(/bin/zsh -f -c 'source "$1"; if command -v nvm >/dev/null; then exit 1; fi' zsh "$root/.zshrc" 2>&1)
[[ -z "$result" ]]
printf 'Zsh nvm startup checks passed\n'
