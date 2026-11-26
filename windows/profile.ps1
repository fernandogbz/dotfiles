# Perfil de PowerShell -> ~/dotfiles/windows/profile.ps1
$env:DOTFILES = "$HOME\dotfiles"
$env:PROJECTS = "$HOME\Documents\Programming\Projects"

function reload { . $PROFILE.CurrentUserAllHosts }
function dotfiles { code $env:DOTFILES }
function pj { Set-Location $env:PROJECTS; Get-ChildItem }
function up { winget upgrade --all --accept-source-agreements --accept-package-agreements }
function mg([string]$Path) { New-Item -ItemType Directory -Force $Path | Out-Null; Set-Location $Path }
function cdl([string]$Path) { Set-Location $Path; Get-ChildItem }
