#!/usr/bin/env bash
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export HOME="$scratch/home"
mkdir -p "$HOME" "$scratch/bin"
export PATH="$scratch/bin:$PATH"
export HOMEBREW_PREFIX="$scratch/brew-prefix"

# A failed clone must not reach the package or configuration steps.
for cmd in sudo curl gh npm; do
  printf '#!/bin/bash\nexit 0\n' > "$scratch/bin/$cmd"
done
printf '#!/bin/bash\nexec /bin/sleep 0.01\n' > "$scratch/bin/sleep"
# shellcheck disable=SC2016
printf '#!/bin/bash\n[[ $1 == shellenv ]] && exit 0\nexit 99\n' > "$scratch/bin/brew"
# shellcheck disable=SC2016
printf '#!/bin/bash\nprintf "%%s\\n" "$1" >> "$HOME/git-calls"\nexit "${MOCK_GIT_RESULT:-23}"\n' > "$scratch/bin/git"
chmod +x "$scratch/bin/"*
printf 'original\n' > "$HOME/.zshrc"
# Invoke the public installer, with only native dependencies replaced by stubs.
status=0
bash "$root/.macos" > "$scratch/stdout" 2> "$scratch/stderr" || status=$?
if [[ "$status" != 23 || $(<"$HOME/git-calls") != clone || $(<"$HOME/.zshrc") != original || -L "$HOME/.zshrc" || -e "$HOME/.zshrc.bak" ]] ||
  grep -q 'Listo\|Programas (Brewfile)' "$scratch/stdout" || ! grep -Fq 'No se pudo clonar' "$scratch/stderr"; then
  printf 'FAIL: clone status=%s; setup did not stop before touching configuration\n' "$status" >&2
  exit 1
fi

# Exercise the actual link function without launching installers or changing the real HOME.
awk '$0=="require_file() {" || $0=="link() {"{p=1} p{print} $0=="}"{p=0}' "$root/.macos" > "$scratch/link-functions.sh"
# shellcheck disable=SC1091
source "$scratch/link-functions.sh"
printf 'source\n' > "$scratch/source"
printf 'existing backup\n' > "$HOME/.zshrc.bak"
link "$scratch/source" "$HOME/.zshrc"
[[ $(<"$HOME/.zshrc.bak") == 'existing backup' && $(<"$HOME/.zshrc.bak.1") == original && $(readlink "$HOME/.zshrc") == "$scratch/source" ]]
link "$scratch/source" "$HOME/.zshrc"
[[ ! -e "$HOME/.zshrc.bak.2" && $(readlink "$HOME/.zshrc") == "$scratch/source" ]]
printf 'keep me\n' > "$HOME/.gitconfig"
if link "$scratch/missing" "$HOME/.gitconfig" 2> "$scratch/link-error"; then
  echo 'FAIL: link creation accepted a missing source' >&2
  exit 1
fi
[[ $(<"$HOME/.gitconfig") == 'keep me' && ! -L "$HOME/.gitconfig" && ! -e "$HOME/.gitconfig.bak" ]]
grep -Fq 'No existe el archivo de origen' "$scratch/link-error"

# Packages are best-effort: setup should continue but report a partial failure.
mkdir -p "$HOME/dotfiles/.git" "$HOME/.oh-my-zsh" "$HOME/claude-skills/skills/mock" "$HOMEBREW_PREFIX/opt/nvm"
printf 'nvm() { return 0; }\n' > "$HOMEBREW_PREFIX/opt/nvm/nvm.sh"
for file in Brewfile .zshrc .gitconfig .gitignore_global; do touch "$HOME/dotfiles/$file"; done
status=0
MOCK_GIT_RESULT=0 bash "$root/.macos" > "$scratch/stdout" 2> "$scratch/stderr" || status=$?
[[ "$status" == 1 && $(readlink "$HOME/.zshrc") == "$HOME/dotfiles/.zshrc" && -d "$HOME/.claude/skills/mock" ]]
! grep -q 'Listo' "$scratch/stdout" || exit 1
grep -Fxq 'Algunos paquetes de Homebrew fallaron.' "$scratch/stderr"
grep -Fxq 'Configuración incompleta. Revisa los errores de arriba antes de volver a correr el script.' "$scratch/stderr"
# shellcheck disable=SC2016
printf '#!/bin/bash\n[[ $1 != shellenv ]] || printf "false\\n"\nexit 0\n' > "$scratch/bin/brew"
: > "$HOME/git-calls"
status=0
MOCK_GIT_RESULT=0 bash "$root/.macos" > "$scratch/stdout" 2> "$scratch/stderr" || status=$?
[[ "$status" == 1 && ! -s "$HOME/git-calls" ]]
! grep -q 'Listo' "$scratch/stdout" || exit 1
grep -Fxq 'No se pudo aplicar el entorno de Homebrew.' "$scratch/stderr"
printf 'macOS bootstrap regression checks passed\n'
