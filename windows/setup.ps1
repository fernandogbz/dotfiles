# Configura un PC Windows nuevo de Fernando (fernandogbz).
# Uso (PowerShell como administrador):
#   Set-ExecutionPolicy -Scope Process Bypass -Force; irm https://raw.githubusercontent.com/fernandogbz/dotfiles/main/windows/setup.ps1 | iex
# Se puede volver a correr: lo que ya está instalado se salta.

$ErrorActionPreference = 'Continue'
$RepoUrl  = 'https://github.com/fernandogbz/dotfiles.git'
$Dotfiles = "$HOME\dotfiles"

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Green }

function Update-PathFromRegistry {
  $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}

# Enlaza target -> source; si ya había un archivo real, lo guarda como .bak
function New-DotLink($source, $target) {
  New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
  $item = Get-Item $target -Force -ErrorAction SilentlyContinue
  if ($item -and -not $item.LinkType) { Move-Item $target "$target.bak" -Force }
  elseif ($item) { Remove-Item $target -Force }
  New-Item -ItemType SymbolicLink -Path $target -Target $source | Out-Null
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host 'Abre PowerShell como administrador y vuelve a correr el comando.' -ForegroundColor Red; return }

Write-Host "Hola $env:USERNAME, vamos a configurar este PC."

###############################################################################
Write-Step "Repo dotfiles en $Dotfiles"
###############################################################################
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
  winget install --id Git.Git --exact --silent --accept-source-agreements --accept-package-agreements
  Update-PathFromRegistry
}
if (Test-Path "$Dotfiles\.git") { git -C $Dotfiles pull --ff-only } else { git clone $RepoUrl $Dotfiles }

###############################################################################
Write-Step 'Programas (winget.json)'
###############################################################################
# Si uno falla, winget sigue con los demás y avisa al final
winget import --import-file "$Dotfiles\windows\winget.json" --ignore-unavailable --accept-source-agreements --accept-package-agreements
Update-PathFromRegistry

###############################################################################
Write-Step 'Archivos de configuración'
###############################################################################
New-DotLink "$Dotfiles\.gitconfig"            "$HOME\.gitconfig"
New-DotLink "$Dotfiles\.gitignore_global"     "$HOME\.gitignore_global"
New-DotLink "$Dotfiles\claude\settings.json"  "$HOME\.claude\settings.json"
New-DotLink "$Dotfiles\windows\profile.ps1"   $PROFILE.CurrentUserAllHosts
git config --file "$HOME\.gitconfig.local" core.autocrlf true

foreach ($pair in @(@('vscode', 'Code'), @('cursor', 'Cursor'))) {
  New-DotLink "$Dotfiles\editor\$($pair[0])\settings.json" "$env:APPDATA\$($pair[1])\User\settings.json"
  New-DotLink "$Dotfiles\editor\keybindings.json"          "$env:APPDATA\$($pair[1])\User\keybindings.json"
}

###############################################################################
Write-Step 'Extensiones de VS Code y Cursor'
###############################################################################
foreach ($pair in @(@('vscode', 'code'), @('cursor', 'cursor'))) {
  if (Get-Command $pair[1] -ErrorAction SilentlyContinue) {
    Get-Content "$Dotfiles\editor\$($pair[0])\extensions.txt" | Where-Object { $_ } | ForEach-Object {
      & $pair[1] --install-extension $_ --force | Out-Null
      if ($LASTEXITCODE -ne 0) { Write-Host "  falló $_ en $($pair[1])" }
    }
  } else { Write-Host "  '$($pair[1])' no está en el PATH; vuelve a correr el script tras reiniciar" }
}

###############################################################################
Write-Step 'Node (nvm) y paquetes globales'
###############################################################################
if (Get-Command nvm -ErrorAction SilentlyContinue) {
  nvm install lts
  nvm use lts
  Update-PathFromRegistry
  npm install -g opencode-ai @playwright/cli
} else { Write-Host '  nvm no está en el PATH todavía; reinicia y vuelve a correr el script' }

New-Item -ItemType Directory -Force "$HOME\Documents\Programming\Projects" | Out-Null

###############################################################################
Write-Step 'Ajustes de Windows'
###############################################################################
$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$personalize = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$settings = @(
  @($personalize, 'AppsUseLightTheme', 0),     # modo oscuro (apps)
  @($personalize, 'SystemUsesLightTheme', 0),  # modo oscuro (sistema)
  @($adv, 'HideFileExt', 0),                   # mostrar extensiones
  @($adv, 'Hidden', 1),                        # mostrar archivos ocultos
  @($adv, 'LaunchTo', 1),                      # el Explorador abre en "Este equipo"
  @($adv, 'TaskbarAl', 1),                     # barra de tareas centrada
  @($adv, 'ShowTaskViewButton', 1),            # botón de vista de tareas
  @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Search', 'SearchboxTaskbarMode', 1)  # búsqueda como ícono
)
foreach ($s in $settings) {
  try {
    New-Item -Path $s[0] -Force -ErrorAction SilentlyContinue | Out-Null
    Set-ItemProperty -Path $s[0] -Name $s[1] -Value $s[2] -Type DWord -ErrorAction Stop
  } catch { Write-Host "  no se pudo cambiar $($s[1]): $_" }
}

# Apps preinstaladas que sobran (se pueden reinstalar desde la Microsoft Store)
$bloat = @(
  'Microsoft.BingNews', 'Microsoft.BingWeather', 'Microsoft.BingSearch', 'Microsoft.GetHelp',
  'Microsoft.Getstarted', 'Microsoft.MicrosoftSolitaireCollection', 'Microsoft.People',
  'Microsoft.WindowsFeedbackHub', 'Microsoft.WindowsMaps', 'Microsoft.549981C3F5F10',
  'Clipchamp.Clipchamp', 'MicrosoftCorporationII.MicrosoftFamily', 'Microsoft.PowerAutomateDesktop'
)
foreach ($app in $bloat) {
  Get-AppxPackage -Name $app -ErrorAction SilentlyContinue | Remove-AppxPackage -ErrorAction SilentlyContinue
  Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object DisplayName -EQ $app |
    Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Out-Null
}

Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue  # aplica los cambios (se reinicia solo)

###############################################################################
Write-Step 'GitHub'
###############################################################################
if (Get-Command gh -ErrorAction SilentlyContinue) {
  gh auth status *> $null
  if ($LASTEXITCODE -ne 0) { gh auth login --web --git-protocol https }
  gh auth setup-git
}

###############################################################################
Write-Step 'Skills de Claude Code'
###############################################################################
# Repo privado: va después de gh auth
$Skills = "$HOME\claude-skills"
if (Test-Path "$Skills\.git") { git -C $Skills pull --ff-only }
elseif (Get-Command gh -ErrorAction SilentlyContinue) { gh repo clone fernandogbz/claude-skills $Skills }
if (Test-Path "$Skills\skills") {
  New-Item -ItemType Directory -Force "$HOME\.claude\skills" | Out-Null
  Copy-Item "$Skills\skills\*" "$HOME\.claude\skills\" -Recurse -Force
  if (Get-Command npm -ErrorAction SilentlyContinue) {
    Get-ChildItem "$HOME\.claude\skills\*\scripts\package.json" -ErrorAction SilentlyContinue | ForEach-Object {
      Push-Location $_.DirectoryName; npm install --silent; Pop-Location
    }
  }
} else { Write-Host '  no se pudo clonar claude-skills; corre el script de nuevo después de gh auth login' }

Write-Step 'Listo. Reinicia el PC para que todo quede aplicado.'
