# Perfil de PowerShell -> ~/dotfiles/windows/profile.ps1
$env:DOTFILES = "$HOME\dotfiles"
$env:PROJECTS = "$HOME\Documents\Programming\Projects"

# Keep commands in the interactive session when the profile is loaded from reload.
function global:reload { . $PROFILE.CurrentUserAllHosts }
function global:dotfiles { code $env:DOTFILES }
function global:pj { Set-Location $env:PROJECTS; Get-ChildItem }
function global:up { winget upgrade --all --accept-source-agreements --accept-package-agreements }
function global:mg([string]$Path) { New-Item -ItemType Directory -Force $Path | Out-Null; Set-Location $Path }
function global:cdl([string]$Path) { Set-Location $Path; Get-ChildItem }
