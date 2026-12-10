<#
.SYNOPSIS
    Registers VTE-AI-Skills in GitHub Copilot CLI for the current Windows user. Requires PowerShell 7+.

.DESCRIPTION
    All paths are resolved from this script's location (<repo>\tools): clone the repository anywhere, then run it.

    Install:
      - registers <repo>\skills as a Copilot skill directory ("copilot skill add"; running it twice is harmless);
      - adds <repo>\instructions to the user environment variable COPILOT_CUSTOM_INSTRUCTIONS_DIRS
        (comma-separated list; other entries are kept).
    Uninstall (-Uninstall): removes both registrations, keeping other entries.

    Restart your terminal and Copilot CLI afterwards so the environment variable is picked up.

.PARAMETER Uninstall
    Remove the registrations instead of adding them.

.EXAMPLE
    .\tools\Install.ps1 -WhatIf
    Shows what would change, changes nothing.

.EXAMPLE
    .\tools\Install.ps1

.EXAMPLE
    .\tools\Install.ps1 -Uninstall
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'

if ($PSVersionTable.PSVersion.Major -lt 7) {
    throw "PowerShell 7 or later is required (current: $($PSVersionTable.PSVersion)). Install it with 'winget install Microsoft.PowerShell', then run: pwsh -File .\tools\Install.ps1"
}

$envName      = 'COPILOT_CUSTOM_INSTRUCTIONS_DIRS'
$repoRoot     = Split-Path -Parent $PSScriptRoot
$skillsDir    = Join-Path $repoRoot 'skills'
$instructions = Join-Path $repoRoot 'instructions'

function Get-NormalizedPath([string]$Path) {
    [IO.Path]::GetFullPath($Path).TrimEnd('\')
}

function Get-InstructionDirs {
    $value = [Environment]::GetEnvironmentVariable($envName, 'User')
    if ([string]::IsNullOrWhiteSpace($value)) { return @() }
    @($value.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

function Set-InstructionDirs([string[]]$Dirs) {
    $value = if ($Dirs.Count -gt 0) { $Dirs -join ',' } else { $null }
    [Environment]::SetEnvironmentVariable($envName, $value, 'User')
    if ($null -eq $value) { Remove-Item -Path "Env:$envName" -ErrorAction SilentlyContinue }
    else { Set-Item -Path "Env:$envName" -Value $value }
}

function Invoke-Copilot([string[]]$Arguments) {
    # Failures are handled through the exit code, even if the user's profile turns native errors into exceptions.
    $PSNativeCommandUseErrorActionPreference = $false
    $output = & copilot @Arguments 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    $output | ForEach-Object { Write-Host "  $_" }
    return $code
}

# --- Preconditions -----------------------------------------------------------
if (-not (Get-Command copilot -ErrorAction SilentlyContinue)) {
    throw "Copilot CLI ('copilot') was not found on PATH. Install it first."
}
foreach ($dir in $skillsDir, $instructions) {
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        throw "Missing folder '$dir'. Run this script from a full clone of the repository."
    }
}
if ($instructions.Contains(',')) {
    throw "The repository path contains a comma, which $envName uses as separator: '$instructions'. Clone it elsewhere."
}

$instructionsKey = Get-NormalizedPath $instructions
$currentDirs     = Get-InstructionDirs
$otherDirs       = @($currentDirs | Where-Object { (Get-NormalizedPath $_) -ine $instructionsKey })
$isRegistered    = $otherDirs.Count -ne $currentDirs.Count

# --- Skills ------------------------------------------------------------------
$verb = if ($Uninstall) { 'remove' } else { 'add' }
if ($PSCmdlet.ShouldProcess($skillsDir, "copilot skill $verb")) {
    Write-Host "Skills: copilot skill $verb '$skillsDir'"
    $code = Invoke-Copilot @('skill', $verb, $skillsDir)
    if ($code -ne 0) {
        if ($Uninstall) { Write-Warning "copilot skill remove returned $code (the folder was probably not registered)." }
        else { throw "copilot skill add failed with exit code $code." }
    }
}

# --- Instructions ------------------------------------------------------------
if ($Uninstall) {
    if (-not $isRegistered) {
        Write-Host "Instructions: '$instructions' is not in $envName, nothing to remove."
    }
    elseif ($PSCmdlet.ShouldProcess("$envName (User)", "Remove '$instructions'")) {
        Set-InstructionDirs $otherDirs
        Write-Host "Instructions: removed '$instructions' from $envName."
    }
}
else {
    if ($isRegistered) {
        Write-Host "Instructions: '$instructions' is already in $envName."
    }
    elseif ($PSCmdlet.ShouldProcess("$envName (User)", "Add '$instructions'")) {
        Set-InstructionDirs (@($otherDirs) + $instructions)
        Write-Host "Instructions: added '$instructions' to $envName."
    }
}

# --- Summary -----------------------------------------------------------------
if (-not $WhatIfPreference) {
    $final = [Environment]::GetEnvironmentVariable($envName, 'User')
    Write-Host ""
    Write-Host "$envName (User) = $(if ($final) { $final } else { '<not set>' })"
    Write-Host "Restart your terminal and Copilot CLI, then check with: copilot skill list ; copilot instruction list"
}
