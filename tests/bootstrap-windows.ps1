$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$scratch = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $scratch | Out-Null
$failures = @()

try {
  $setup = Join-Path $root 'windows/setup.ps1'
  $tokens = $null
  $errors = $null
  $ast = [System.Management.Automation.Language.Parser]::ParseFile($setup, [ref]$tokens, [ref]$errors)
  if ($errors) { throw ($errors -join "`n") }

  # Isolate the checkout and replace the platform/privilege check; mocked package and Git commands prevent writes.
  $setupText = Get-Content -LiteralPath $setup -Raw
  foreach ($replacement in @(@('$isAdmin', '$isAdmin = $true'), @('$Dotfiles', '$Dotfiles = Join-Path $scratch dotfiles'))) {
    $assignment = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -eq $replacement[0] }, $false)
    $offset = $assignment.Extent.StartOffset
    $setupText = $setupText.Remove($offset, $assignment.Extent.EndOffset - $offset).Insert($offset, $replacement[1])
  }
  $setupCommand = [scriptblock]::Create($setupText)

  & {
    function winget { throw 'Setup reached winget after failed clone' }
    function git {
      if ($args[0] -ne 'clone') { throw 'Unstubbed Git invocation' }
      Set-Variable -Name LASTEXITCODE -Scope 1 -Value 23
    }
    $caught = $null
    $output = @()
    try { & $setupCommand 6>&1 | ForEach-Object { $output += $_ } } catch { $caught = $_.Exception.Message }
    if ($caught -notlike '*No se pudo clonar*23*' -or ($output -join "`n") -match 'Listo|Programas' -or (Get-ChildItem -LiteralPath $scratch -Force)) {
      throw "FAIL: setup did not abort on clone failure: $caught"
    }
  }
} catch { $failures += $_.Exception.Message }

# Git may already be installed even when winget exits nonzero; the refreshed PATH decides.
$cloneError = 'No se pudo clonar el repo dotfiles (código 23).'
foreach ($case in @(@(42, $true, $cloneError), @(0, $true, $cloneError), @(
    42, $false, 'Git no está disponible en el PATH (winget install: código 42).'), @(
    0, $false, 'Git no está disponible en el PATH (winget install: código 0).'))) {
  try {
    & {
      $wingetExit, $available, $expected = $case
      $calls = [System.Collections.Generic.List[string]]::new()
      $mockSetup = [scriptblock]::Create(($setupText.Replace('$HOME', '$scratch') -replace '(?m)^  \$env:Path = .*', '  $calls.Add(''refresh'')'))
      function Get-Command {
        [CmdletBinding()] param($Name)
        switch ($Name) {
          'winget' { 'mock winget' }
          'git' { if ($available -and $calls.Contains('refresh')) { 'mock git' } }
          default { throw "Unstubbed command lookup: $Name" }
        }
      }
      function winget {
        if ($args[0] -ne 'install' -or $args[2] -ne 'Git.Git') { throw 'Unstubbed winget invocation' }
        $calls.Add('install')
        Set-Variable -Name LASTEXITCODE -Scope 1 -Value $wingetExit
      }
      function git {
        if ($args[0] -ne 'clone') { throw 'Unstubbed Git invocation' }
        $calls.Add('clone')
        Set-Variable -Name LASTEXITCODE -Scope 1 -Value 23
      }
      $caught = $null
      $output = @()
      try { & $mockSetup 6>&1 3>&1 2>&1 | ForEach-Object { $output += $_ } } catch { $caught = $_.Exception.Message }
      $expectedCalls = if ($available) { 'install,refresh,clone' } else { 'install,refresh' }
      $expectedOutput = "Hola $env:USERNAME, vamos a configurar este PC.`n`n==> Repo dotfiles en $(Join-Path $scratch dotfiles)"
      if ($caught -cne $expected -or ($calls -join ',') -cne $expectedCalls -or
          ($output -join "`n") -cne $expectedOutput -or (Get-ChildItem -LiteralPath $scratch -Force)) {
        throw "FAIL: winget exit $wingetExit, Git available ${available}: $caught; calls: $calls"
      }
    }
  } catch { $failures += $_.Exception.Message }
}

try {
  foreach ($name in 'Assert-SourceFile', 'New-DotLink') {
    $function = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name }, $false)
    . ([scriptblock]::Create($function.Extent.Text))
  }
  $source = Join-Path $scratch 'source'
  $target = Join-Path $scratch 'target'
  Set-Content -LiteralPath $source 'source'
  Set-Content -LiteralPath $target 'original'
  Set-Content -LiteralPath "$target.bak" 'existing backup'
  New-DotLink $source $target
  if ((Get-Content -LiteralPath "$target.bak") -ne 'existing backup' -or (Get-Content -LiteralPath "$target.bak.1") -ne 'original' -or -not (Get-Item -LiteralPath $target).LinkType) {
    throw 'FAIL: existing backup was not preserved or link was not installed'
  }
  New-DotLink $source $target
  if (Test-Path -LiteralPath "$target.bak.2") { throw 'FAIL: relinking made a needless backup' }
  $protected = Join-Path $scratch 'protected'
  Set-Content -LiteralPath $protected 'keep me'
  $caught = $null
  try { New-DotLink (Join-Path $scratch 'missing') $protected } catch { $caught = $_.Exception.Message }
  if ($caught -notlike '*No existe el archivo de origen*' -or (Get-Content -LiteralPath $protected) -ne 'keep me' -or (Test-Path -LiteralPath "$protected.bak")) {
    throw 'FAIL: missing source changed existing configuration'
  }
} catch { $failures += $_.Exception.Message }

try {
  $dot = Join-Path $scratch 'dotfiles'
  New-Item -ItemType Directory -Force -Path "$dot/windows", "$dot/.git", "$scratch/claude-skills/skills/test" | Out-Null
  foreach ($file in 'windows/winget.json', '.gitconfig', '.gitignore_global', 'windows/profile.ps1') {
    Set-Content -LiteralPath (Join-Path $dot $file) 'fixture'
  }
  $PROFILE.CurrentUserAllHosts = Join-Path $scratch 'linked-profile.ps1'
  # Replace HOME before executing anything, and mock every Windows-specific operation.
  $partial = $setupText.Replace('$HOME', '$scratch') -replace '(?m)^  \$env:Path = .*', '  # No registry PATH in the test.'
  & {
    foreach ($cmd in 'winget', 'git', 'nvm', 'npm', 'gh') {
      Set-Item "Function:$cmd" { Set-Variable -Name LASTEXITCODE -Scope 1 -Value 0 }
    }
    function New-Item {
      [CmdletBinding()] param([Parameter(Position=0)]$Path, $ItemType, $Target, [switch]$Force)
      if ($Path -notlike 'HKCU:*') { Microsoft.PowerShell.Management\New-Item @PSBoundParameters }
    }
    function Set-ItemProperty { [CmdletBinding()] param($Path, $Name, $Value, $Type) }
    function Get-AppxPackage { [CmdletBinding()] param($Name) if ($Name -eq 'Microsoft.BingNews') { $Name } }
    function Remove-AppxPackage { [CmdletBinding()] param([Parameter(ValueFromPipeline)]$Name) process { Write-Error 'Access is denied' } }
    function Get-AppxProvisionedPackage { [CmdletBinding()] param([switch]$Online) }
    function Remove-AppxProvisionedPackage { [CmdletBinding()] param([switch]$Online) }
    function Stop-Process { [CmdletBinding()] param($Name, [switch]$Force) }
    $caught = $null
    $output = @()
    try { & ([scriptblock]::Create($partial)) 6>&1 3>&1 | ForEach-Object { $output += $_ } } catch { $caught = $_.Exception.Message }
    $messages = $output -join "`n"
    if ($caught -notlike '*Configuración incompleta*' -or $messages -match 'Listo' -or $messages -notmatch 'Microsoft.BingNews.*Access is denied') {
      throw "FAIL: failed Appx removal was not reported as partial: $caught"
    }
  }
} catch { $failures += $_.Exception.Message }

try {
  $profilePath = Join-Path $scratch 'profile.ps1'
  $profileText = Get-Content -LiteralPath (Join-Path $root 'windows/profile.ps1') -Raw
  $PROFILE.CurrentUserAllHosts = $profilePath
  $profileText -replace 'Set-Location \$env:PROJECTS; Get-ChildItem', "'first definition'" | Set-Content -LiteralPath $profilePath
  . $profilePath
  if ((pj) -ne 'first definition') { throw 'FAIL: initial profile did not load' }
  $profileText -replace 'Set-Location \$env:PROJECTS; Get-ChildItem', "'updated definition'" | Set-Content -LiteralPath $profilePath
  reload
  if ((pj) -ne 'updated definition') { throw 'FAIL: reload did not update the interactive function' }
} catch { $failures += $_.Exception.Message }
finally { Remove-Item -LiteralPath $scratch -Recurse -Force }

if ($failures) { throw ($failures -join "`n") }
Write-Output 'PowerShell bootstrap regression checks passed'
