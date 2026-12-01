# Comandos y aliases

Todo lo que queda disponible en la terminal después de correr el setup.
En el Mac viven en `.zshrc`; en Windows, en `windows/profile.ps1`.

## Mis aliases (Mac y Windows)

| Comando | Qué hace | Ejemplo |
| --- | --- | --- |
| `pj` | Va a la carpeta de proyectos (`~/Documents/Programming/Projects`) y la lista | `pj` |
| `mg <carpeta>` | Crea una carpeta y entra en ella | `mg nuevo-proyecto` |
| `cdl <carpeta>` | Entra a una carpeta y lista su contenido | `cdl src` |
| `up` | Actualiza todos los programas (Mac: `brew update/upgrade/cleanup`; Windows: `winget upgrade --all`) | `up` |
| `reload` | Recarga la configuración de la terminal después de editarla | `reload` |
| `zshconfig` (Mac) / `dotfiles` (Windows) | Abre este repo en VS Code para editar la configuración | `zshconfig` |

## Git (plugin `git` de oh-my-zsh, solo Mac)

Los más útiles. La lista completa se ve con `alias | grep git`.

| Alias | Equivale a | Qué hace |
| --- | --- | --- |
| `gst` | `git status` | Ver qué cambió |
| `ga <archivo>` | `git add` | Preparar un archivo para el commit |
| `gaa` | `git add --all` | Preparar todos los cambios |
| `gcmsg "msg"` | `git commit -m` | Hacer commit con mensaje |
| `gp` | `git push` | Subir commits |
| `gl` | `git pull` | Bajar cambios |
| `gco <rama>` | `git checkout` | Cambiar de rama |
| `gcb <rama>` | `git checkout -b` | Crear una rama y cambiarse a ella |
| `gb` | `git branch` | Listar ramas |
| `gd` | `git diff` | Ver las diferencias |
| `glog` | `git log --oneline --decorate --graph` | Historial resumido |
| `gsta` / `gstp` | `git stash push` / `git stash pop` | Guardar cambios a un lado y recuperarlos |

## Setup de un equipo nuevo

| Comando | Qué hace |
| --- | --- |
| `bash -c "$(curl -fsSL https://raw.githubusercontent.com/fernandogbz/dotfiles/main/.macos)"` | Configura un Mac desde cero |
| `Set-ExecutionPolicy -Scope Process Bypass -Force; irm https://raw.githubusercontent.com/fernandogbz/dotfiles/main/windows/setup.ps1 \| iex` | Configura un PC Windows desde cero (PowerShell como administrador) |
| `gh repo list fernandogbz --limit 200 --json name -q '.[].name' \| xargs -I{} gh repo clone fernandogbz/{}` | Clona todos mis repos de GitHub en la carpeta actual (Mac). Córrelo dentro de `pj` |

## Mantener el repo al día

| Comando | Qué hace |
| --- | --- |
| `brew bundle dump --force --file ~/dotfiles/Brewfile` | Mac: guarda en el `Brewfile` las apps que instalaste a mano |
| `winget export -o $HOME\dotfiles\windows\winget.json` | Windows: lo mismo con winget |
| `code --list-extensions > ~/dotfiles/editor/vscode/extensions.txt` | Guarda las extensiones de VS Code (para Cursor: `cursor --list-extensions > ~/dotfiles/editor/cursor/extensions.txt`) |
| `cd ~/dotfiles && gaa && gcmsg "update" && gp` | Sube los cambios del repo a GitHub |

Los settings de VS Code, Cursor, git y Claude Code están enlazados al repo, así que cualquier cambio que hagas en esas apps ya queda en `~/dotfiles`. Solo falta el commit.

## Homebrew (Mac)

| Comando | Qué hace |
| --- | --- |
| `brew install <nombre>` | Instala una herramienta de terminal |
| `brew install --cask <nombre>` | Instala una app |
| `brew search <texto>` | Busca un paquete |
| `brew services start postgresql@16` | Enciende una base de datos (también `mysql`, `mongodb-community`) |
| `brew services stop <nombre>` | La apaga |

## Node

| Comando | Qué hace |
| --- | --- |
| `nvm install --lts` | Instala la última versión LTS de Node |
| `nvm use <versión>` | Cambia de versión de Node |
| `nvm ls` | Lista las versiones instaladas |
