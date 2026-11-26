# dotfiles

Mi configuración (fernandogbz) para dejar un computador nuevo listo con un solo comando, en macOS o Windows.

## Mac nuevo

Abre la Terminal y corre:

```bash
curl -fsSL https://raw.githubusercontent.com/fernandogbz/dotfiles/main/.macos | bash
```

Hace esto:

1. Instala Homebrew y clona este repo en `~/dotfiles`.
2. Instala todo lo del `Brewfile` (apps, herramientas, bases de datos, fuente JetBrains Mono).
3. Instala oh-my-zsh y enlaza `.zshrc`, `.gitconfig`, `.gitignore_global`, los settings de VS Code/Cursor y los de Claude Code.
4. Instala las extensiones de VS Code y Cursor.
5. Instala Node LTS con nvm, más `opencode-ai` y `@playwright/cli`.
6. Aplica los ajustes de macOS: modo oscuro, Finder con extensiones y archivos ocultos visibles, Dock, teclado y capturas.
7. Inicia sesión en GitHub con `gh auth login`.

## PC Windows nuevo

Abre PowerShell **como administrador** y corre:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force; irm https://raw.githubusercontent.com/fernandogbz/dotfiles/main/windows/setup.ps1 | iex
```

Hace lo mismo con winget (`windows/winget.json`). Además deja el modo oscuro, muestra extensiones y archivos ocultos, ajusta la barra de tareas y quita las apps preinstaladas que no uso.

## Estructura

| Archivo | Qué es |
| --- | --- |
| `.macos` | Script de arranque del Mac |
| `Brewfile` | Apps y herramientas del Mac |
| `.zshrc` | Terminal del Mac (aliases: `pj`, `up`, `reload`, `mg`, `cdl`) |
| `windows/setup.ps1` | Script de arranque de Windows |
| `windows/winget.json` | Apps de Windows |
| `windows/profile.ps1` | Perfil de PowerShell (mismos aliases) |
| `.gitconfig`, `.gitignore_global` | Git, en ambos sistemas |
| `editor/` | Settings, atajos y extensiones de VS Code y Cursor |
| `claude/settings.json` | Settings de Claude Code |

Los archivos se **enlazan** (symlink): si cambias un ajuste en VS Code, el cambio queda en este repo. Después solo haces commit.

## Mantenerlo al día

```bash
brew bundle dump --force --file ~/dotfiles/Brewfile   # Mac: guardar apps nuevas
code --list-extensions > ~/dotfiles/editor/vscode/extensions.txt
```

```powershell
winget export -o $HOME\dotfiles\windows\winget.json   # Windows: guardar apps nuevas
```

## Lo que no está aquí (a mano)

- Llaves SSH (`~/.ssh/lc_*`): cópialas de forma segura, nunca al repo.
- Licencias y logins (Adobe, Office, Steam, etc.).
- Cinema 4D y PSeInt no están en Homebrew: se instalan desde su web.
