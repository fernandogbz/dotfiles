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
# Exercise standard-path discovery on both a rerun and a fresh install, with neither real prefix in play.
prefix="$scratch/standard"
mkdir -p "$prefix/bin" "$scratch/no-brew"
sed "s|/opt/homebrew/bin/brew|$prefix/bin/brew|g; s|/usr/local/bin/brew|$scratch/other/bin/brew|g" "$root/.macos" > "$scratch/setup"
for cmd in sudo sleep git; do ln -s "$scratch/bin/$cmd" "$scratch/no-brew/$cmd"; done
for cmd in whoami grep; do ln -s "$(command -v "$cmd")" "$scratch/no-brew/$cmd"; done
printf '#!/bin/bash\nexit 0\n' > "$scratch/fake-brew"
cp "$scratch/fake-brew" "$prefix/bin/brew"
chmod +x "$scratch/fake-brew" "$prefix/bin/brew"
# shellcheck disable=SC2016
printf '#!/bin/bash\nprintf "download\\n" >> "$HOME/downloads"\nprintf "/bin/cp %%q %%q\\n" %q %q\n' "$scratch/fake-brew" "$prefix/bin/brew" > "$scratch/no-brew/curl"
chmod +x "$scratch/no-brew/curl"
for scenario in rerun install; do
  export HOME="$scratch/$scenario"
  mkdir -p "$HOME"
  if [[ "$scenario" == install ]]; then mv "$prefix/bin/brew" "$scratch/used-brew"; fi
  status=0
  PATH="$scratch/no-brew" /bin/bash "$scratch/setup" > "$scratch/stdout" 2> "$scratch/stderr" || status=$?
  if [[ "$scenario" == rerun && -e "$HOME/downloads" ]]; then
    echo 'FAIL: Homebrew rerun downloaded the installer despite the executable at the standard path' >&2
    exit 1
  fi
  expected_stdout=$(printf 'Hola %s, vamos a configurar este Mac.\n\n\033[1;32m==> Homebrew\033[0m\n\n\033[1;32m==> Repo dotfiles en %s/dotfiles\033[0m\n' "$(whoami)" "$HOME")
  if [[ "$status" != 23 || ! -f "$HOME/git-calls" || $(<"$HOME/git-calls") != clone || $(<"$scratch/stderr") != 'No se pudo clonar el repo dotfiles.' ||
    $(<"$scratch/stdout") != "$expected_stdout" || -e "$HOME/dotfiles" ]] || ! grep -Fxq "eval \"\$($prefix/bin/brew shellenv)\"" "$HOME/.zprofile" ||
    { [[ "$scenario" == install ]] && [[ ! -f "$HOME/downloads" || $(<"$HOME/downloads") != download ]]; }; then
    printf 'FAIL: Homebrew %s status=%s: %s\n' "$scenario" "$status" "$(<"$scratch/stderr")" >&2
    exit 1
  fi
done
printf 'macOS bootstrap regression checks passed\n'
