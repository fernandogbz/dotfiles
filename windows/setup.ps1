# Configura un PC Windows nuevo de Fernando (fernandogbz).
# Uso (PowerShell como administrador):
#   Set-ExecutionPolicy -Scope Process Bypass -Force; irm https://raw.githubusercontent.com/fernandogbz/dotfiles/main/windows/setup.ps1 | iex
# Se puede volver a correr: lo que ya está instalado se salta.

$ErrorActionPreference = 'Continue'
$RepoUrl  = 'https://github.com/fernandogbz/dotfiles.git'
$Dotfiles = "$HOME\dotfiles"

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Green }
$setupWarnings = [System.Collections.Generic.List[string]]::new()
function Add-SetupWarning($message) { $setupWarnings.Add($message); Write-Warning $message }

function Update-PathFromRegistry {
  $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}

function Assert-SourceFile($path) {
  if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "No existe el archivo de origen: $path" }
}

# Preserve existing backups; use .bak, .bak.1, .bak.2, and so on.
function New-DotLink($source, $target) {
  Assert-SourceFile $source
  $item = Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
  if ($item -and $item.PSIsContainer) { throw "No se reemplazará el directorio: $target" }
  New-Item -ItemType Directory -Force -Path (Split-Path -LiteralPath $target) -ErrorAction Stop | Out-Null
  if ($item -and $item.LinkType -ne 'SymbolicLink') {
    $backup = "$target.bak"
    $suffix = 0
    while (Get-Item -LiteralPath $backup -Force -ErrorAction SilentlyContinue) {
      $suffix++
      $backup = "$target.bak.$suffix"
    }
    Move-Item -LiteralPath $target -Destination $backup -ErrorAction Stop
  } elseif ($item) {
    Remove-Item -LiteralPath $target -Force -ErrorAction Stop
  }
  New-Item -ItemType SymbolicLink -Path $target -Target $source -ErrorAction Stop | Out-Null
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host 'Abre PowerShell como administrador y vuelve a correr el comando.' -ForegroundColor Red; return }

Write-Host "Hola $env:USERNAME, vamos a configurar este PC."

###############################################################################
Write-Step "Repo dotfiles en $Dotfiles"
###############################################################################
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { throw 'No se encontró winget.' }
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
  winget install --id Git.Git --exact --silent --accept-source-agreements --accept-package-agreements
  $gitInstallExitCode = $LASTEXITCODE
  Update-PathFromRegistry
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "Git no está disponible en el PATH (winget install: código $gitInstallExitCode)."
  }
}
if (Test-Path -LiteralPath "$Dotfiles\.git") {
  git -C $Dotfiles pull --ff-only
  if ($LASTEXITCODE -ne 0) { throw "No se pudo actualizar el repo dotfiles (código $LASTEXITCODE)." }
} else {
  git clone $RepoUrl $Dotfiles
  if ($LASTEXITCODE -ne 0) { throw "No se pudo clonar el repo dotfiles (código $LASTEXITCODE)." }
}
foreach ($file in 'windows\winget.json', '.gitconfig', '.gitignore_global', 'windows\profile.ps1') {
  Assert-SourceFile (Join-Path $Dotfiles $file)
}

###############################################################################
Write-Step 'Programas (winget.json)'
###############################################################################
# Si uno falla, winget sigue con los demás y avisa al final
winget import --import-file "$Dotfiles\windows\winget.json" --ignore-unavailable --accept-source-agreements --accept-package-agreements
if ($LASTEXITCODE -ne 0) { Add-SetupWarning "Algunos paquetes de winget fallaron (código $LASTEXITCODE)." }
Update-PathFromRegistry

###############################################################################
Write-Step 'Archivos de configuración'
###############################################################################
New-DotLink "$Dotfiles\.gitconfig"            "$HOME\.gitconfig"
New-DotLink "$Dotfiles\.gitignore_global"     "$HOME\.gitignore_global"
New-DotLink "$Dotfiles\windows\profile.ps1"   $PROFILE.CurrentUserAllHosts
git config --file "$HOME\.gitconfig.local" core.autocrlf true
if ($LASTEXITCODE -ne 0) { throw "No se pudo configurar Git (código $LASTEXITCODE)." }

###############################################################################
Write-Step 'Node (nvm) y paquetes globales'
###############################################################################
if (Get-Command nvm -ErrorAction SilentlyContinue) {
  nvm install lts
  if ($LASTEXITCODE -eq 0) { nvm use lts }
  if ($LASTEXITCODE -eq 0) {
    Update-PathFromRegistry
    if (Get-Command npm -ErrorAction SilentlyContinue) {
      npm install -g opencode-ai @playwright/cli
      if ($LASTEXITCODE -ne 0) { Add-SetupWarning 'No se pudieron instalar todos los paquetes de Node.' }
    } else { Add-SetupWarning 'No se encontró npm después de configurar Node.' }
  } else { Add-SetupWarning 'No se pudo configurar Node con nvm.' }
} else { Add-SetupWarning 'nvm no está en el PATH todavía; reinicia y vuelve a correr el script.' }

New-Item -ItemType Directory -Force "$HOME\Documents\Programming\Projects" -ErrorAction Stop | Out-Null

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
  } catch { Add-SetupWarning "No se pudo cambiar $($s[1]): $_" }
}

# Apps preinstaladas que sobran (se pueden reinstalar desde la Microsoft Store)
$bloat = @(
  'Microsoft.BingNews', 'Microsoft.BingWeather', 'Microsoft.BingSearch', 'Microsoft.GetHelp',
  'Microsoft.Getstarted', 'Microsoft.MicrosoftSolitaireCollection', 'Microsoft.People',
  'Microsoft.WindowsFeedbackHub', 'Microsoft.WindowsMaps', 'Microsoft.549981C3F5F10',
  'Clipchamp.Clipchamp', 'MicrosoftCorporationII.MicrosoftFamily', 'Microsoft.PowerAutomateDesktop'
)
foreach ($app in $bloat) {
  try {
    Get-AppxPackage -Name $app -ErrorAction Stop | Remove-AppxPackage -ErrorAction Stop
  } catch { Add-SetupWarning "No se pudo quitar $($app): $_" }
  try {
    Get-AppxProvisionedPackage -Online -ErrorAction Stop | Where-Object DisplayName -EQ $app |
      Remove-AppxProvisionedPackage -Online -ErrorAction Stop | Out-Null
  } catch { Add-SetupWarning "No se pudo quitar el paquete preinstalado $($app): $_" }
}

Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue  # aplica los cambios (se reinicia solo)

###############################################################################
Write-Step 'GitHub'
###############################################################################
if (Get-Command gh -ErrorAction SilentlyContinue) {
  gh auth status *> $null
  if ($LASTEXITCODE -ne 0) { gh auth login --web --git-protocol https }
  if ($LASTEXITCODE -eq 0) { gh auth setup-git }
  if ($LASTEXITCODE -ne 0) { Add-SetupWarning 'No se pudo configurar Git para GitHub.' }
} else { Add-SetupWarning 'No se encontró el CLI de GitHub (gh).' }

###############################################################################
Write-Step 'Skills de Claude Code'
###############################################################################
# Repo privado: va después de gh auth
$Skills = "$HOME\claude-skills"
if (Test-Path "$Skills\.git") {
  git -C $Skills pull --ff-only
  if ($LASTEXITCODE -ne 0) { Add-SetupWarning 'No se pudo actualizar claude-skills.' }
} elseif (Get-Command gh -ErrorAction SilentlyContinue) {
  gh repo clone fernandogbz/claude-skills $Skills
  if ($LASTEXITCODE -ne 0) { Add-SetupWarning 'No se pudo clonar claude-skills.' }
}
if (Test-Path "$Skills\skills") {
  try {
    New-Item -ItemType Directory -Force "$HOME\.claude\skills" -ErrorAction Stop | Out-Null
    Copy-Item "$Skills\skills\*" "$HOME\.claude\skills\" -Recurse -Force -ErrorAction Stop
    if (Get-Command npm -ErrorAction SilentlyContinue) {
      Get-ChildItem "$HOME\.claude\skills\*\scripts\package.json" -ErrorAction SilentlyContinue | ForEach-Object {
        Push-Location $_.DirectoryName -ErrorAction Stop
        try {
          npm install --silent
          if ($LASTEXITCODE -ne 0) { Add-SetupWarning "No se pudieron instalar las dependencias de $($_.DirectoryName)." }
        } finally { Pop-Location }
      }
    }
  } catch { Add-SetupWarning "No se pudieron copiar o configurar las skills de Claude Code: $_" }
} else { Add-SetupWarning 'No se encontró la carpeta de skills de Claude Code.' }

if ($setupWarnings.Count) { throw 'Configuración incompleta. Revisa las advertencias antes de volver a correr el script.' }
Write-Step 'Listo. Reinicia el PC para que todo quede aplicado.'
