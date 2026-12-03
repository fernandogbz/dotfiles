# dotfiles

Mi configuración (fernandogbz) para dejar un computador nuevo listo con un solo comando, en macOS o Windows.

## Mac nuevo

Abre la Terminal y corre:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/fernandogbz/dotfiles/main/.macos)"
```

Hace esto:

1. Instala Homebrew y clona este repo en `~/dotfiles`.
2. Instala todo lo del `Brewfile` (apps, herramientas y bases de datos).
3. Instala oh-my-zsh y enlaza `.zshrc`, `.gitconfig`, `.gitignore_global`.
4. Instala Node LTS con nvm, más `opencode-ai` y `@playwright/cli`.
5. Inicia sesión en GitHub con `gh auth login`.
6. Clona [claude-skills](https://github.com/fernandogbz/claude-skills) en `~/claude-skills` y copia las skills a `~/.claude/skills`.

## PC Windows nuevo

Abre PowerShell **como administrador** y corre:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force; irm https://raw.githubusercontent.com/fernandogbz/dotfiles/main/windows/setup.ps1 | iex
```

Hace lo mismo con winget (`windows/winget.json`). Además deja el modo oscuro, muestra extensiones y archivos ocultos, ajusta la barra de tareas, quita las apps preinstaladas que no uso e instala las skills de Claude Code.

Los ajustes del Mac (Dock, Finder, teclado) no se tocan: quedan como vienen de fábrica.

## Estructura

| Archivo | Qué es |
| --- | --- |
| `.macos` | Script de arranque del Mac |
| `Brewfile` | Apps y herramientas del Mac |
| `.zshrc` | Terminal del Mac (aliases: `pj`, `up`, `reload`, `mg`, `cdl`) |
| `COMANDOS.md` | Qué hace cada comando y alias |
| `windows/setup.ps1` | Script de arranque de Windows |
| `windows/winget.json` | Apps de Windows |
| `windows/profile.ps1` | Perfil de PowerShell (mismos aliases) |
| `.gitconfig`, `.gitignore_global` | Git, en ambos sistemas |
| `tests/` | Pruebas de los scripts con programas simulados (no instalan nada). En el Mac: `bash tests/bootstrap-macos.sh` |

Los archivos se **enlazan** (symlink): si cambias `.zshrc` o `.gitconfig`, el cambio queda en este repo. Si ya existe un archivo de configuración, el instalador lo guarda como `.bak`, `.bak.1`, etc., sin pisar respaldos anteriores.

Si el instalador no puede obtener el repo o faltan archivos requeridos, se detiene antes de enlazar tu configuración. Si ves «Configuración incompleta», revisa los errores o advertencias antes de volver a correr el setup.

VS Code y Cursor no están aquí: sus settings y extensiones se respaldan con *Settings Sync* (sesión de GitHub en el editor).

## Mantenerlo al día

```bash
brew bundle dump --force --file ~/dotfiles/Brewfile   # Mac: guardar apps nuevas
```

```powershell
winget export -o $HOME\dotfiles\windows\winget.json   # Windows: guardar apps nuevas
```

Todos los comandos y aliases están explicados en [COMANDOS.md](COMANDOS.md).

## Lo que no está aquí (a mano)

- Llaves SSH: cópialas de forma segura, nunca al repo.
- Licencias y logins (Office, Steam, etc.).
- Skills de Claude Code: están en [claude-skills](https://github.com/fernandogbz/claude-skills) (privado). Los dos scripts lo clonan en `~/claude-skills` y copian las skills a `~/.claude/skills`.
- Proyectos y archivos personales: no van en este repo. Cada proyecto vive en su propio repo de GitHub, y el resto va a la nube o a un disco externo.

## Ideas pendientes

- **Generador de contraseñas en la terminal** (como el de [rubenpenap/dotfiles](https://github.com/rubenpenap/dotfiles)): crea una contraseña segura y la copia al portapapeles con un solo comando. Sirve para crear claves de bases de datos, `.env` o tokens de prueba sin salir de la terminal. Por ahora no hace falta: Proton Pass ya genera contraseñas, y en el Mac `openssl rand -base64 24` hace lo mismo.
