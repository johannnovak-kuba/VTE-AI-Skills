<#
.SYNOPSIS
    Registers VTE-AI-Skills in GitHub Copilot CLI for the current Windows user. Requires PowerShell 7+.

.DESCRIPTION
    All paths are resolved from this script's location (<repo>\tools): clone the repository anywhere, then run it.

    Install:
      - registers the repository root as a Copilot skill directory ("copilot skill add"; running it twice is harmless).
        It finds skills\<name>\SKILL.md and lets skills read guidelines\ without a prompt each session;
      - asks for your preferences (first run, or when you choose to change them) and writes them to
        %USERPROFILE%\.vte-ai-skills\preferences.instructions.md (hidden folder, outside the repository);
      - adds <repo>\instructions and the preferences folder to the user environment variable
        COPILOT_CUSTOM_INSTRUCTIONS_DIRS (comma-separated list; other entries are kept);
      - adds the Atlassian MCP server "atlassian" (Jira, read-only tools) if it is not configured yet;
      - offers to sign in to Jira: starts Copilot with "/mcp auth atlassian" (sign in, then type /exit).

    Uninstall (-Uninstall): removes the skill directory and both folders from COPILOT_CUSTOM_INSTRUCTIONS_DIRS.
    Keeps your preferences (add -RemovePreferences to delete them) and the Atlassian server
    (remove it with: copilot mcp remove atlassian).

    Restart your terminal and Copilot CLI afterwards so the environment variable is picked up.

.PARAMETER Uninstall
    Remove the registrations instead of adding them.

.PARAMETER RemovePreferences
    With -Uninstall: also delete the preferences file. Local notes are never deleted.

.PARAMETER Language
    Default chat language (English or French). Asked if omitted.

.PARAMETER Autonomy
    Default autonomy mode (step-by-step or autonomous). Asked if omitted.

.PARAMETER WorktreeCommits
    Allow the AI to commit in a dedicated worktree, never pushing (yes or no). Asked if omitted.

.PARAMETER Trigram
    Your 3-letter developer trigram, used in branch names. Asked if omitted.

.PARAMETER NotesDir
    Folder for the AI ticket notes (for example the IA folder of your Obsidian vault).
    Asked if omitted;
    default: %USERPROFILE%\.vte-ai-skills\notes.

.PARAMETER JiraSignIn
    Start Copilot with "/mcp auth atlassian" at the end so you sign in to Jira (yes or no). Asked if omitted;
    the default answer is yes when the Jira server has just been added.

.EXAMPLE
    .\tools\Install.ps1 -WhatIf
    Shows what would change, changes nothing.

.EXAMPLE
    .\tools\Install.ps1
    Installs, asking for the preferences that are not set yet.

.EXAMPLE
    .\tools\Install.ps1 -Language French -Autonomy step-by-step -WorktreeCommits no -Trigram ABC -NotesDir D:\Vault\IA -JiraSignIn no
    Installs without asking.

.EXAMPLE
    .\tools\Install.ps1 -Uninstall
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$Uninstall,
    [switch]$RemovePreferences,
    [ValidateSet('English', 'French')][string]$Language,
    [ValidateSet('step-by-step', 'autonomous')][string]$Autonomy,
    [ValidateSet('yes', 'no')][string]$WorktreeCommits,
    [ValidatePattern('^[A-Za-z]{3}$')][string]$Trigram,
    [string]$NotesDir,
    [ValidateSet('yes', 'no')][string]$JiraSignIn
)

$ErrorActionPreference = 'Stop'

if ($PSVersionTable.PSVersion.Major -lt 7) {
    throw "PowerShell 7 or later is required (current: $($PSVersionTable.PSVersion)). Install it with 'winget install Microsoft.PowerShell', then run: pwsh -File .\tools\Install.ps1"
}

$envName         = 'COPILOT_CUSTOM_INSTRUCTIONS_DIRS'
$repoRoot        = Split-Path -Parent $PSScriptRoot
$skillsDir       = Join-Path $repoRoot 'skills'
$instructions    = Join-Path $repoRoot 'instructions'
$prefsDir        = Join-Path $env:USERPROFILE '.vte-ai-skills'
$prefsFile       = Join-Path $prefsDir 'preferences.instructions.md'
$defaultNotesDir = Join-Path $prefsDir 'notes'

$atlassianName  = 'atlassian'
$atlassianUrl   = 'https://mcp.atlassian.com/v2/mcp'
$atlassianTools = 'atlassianUserInfo,getAccessibleAtlassianResources,discover,executeRead,getJiraIssue'

# Preference name in the parameters -> label in the preferences file, in display order.
$prefLabels = [ordered]@{
    Language        = 'Language'
    Autonomy        = 'Autonomy default'
    WorktreeCommits = 'Worktree commits'
    Trigram         = 'Trigram'
    NotesDir        = 'Notes folder'
}

# --- Helpers -----------------------------------------------------------------
function Get-NormalizedPath([string]$Path) {
    [IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($Path)).TrimEnd('\')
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

function Test-SamePath([string]$A, [string]$B) {
    (Get-NormalizedPath $A) -ieq (Get-NormalizedPath $B)
}

function Invoke-Copilot([string[]]$Arguments, [switch]$Quiet) {
    # Failures are handled through the exit code, even if the user's profile turns native errors into exceptions.
    $PSNativeCommandUseErrorActionPreference = $false
    $output = & copilot @Arguments 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    if (-not $Quiet) { $output | ForEach-Object { Write-Host "  $_" } }
    return $code
}

function Read-Preferences {
    if (-not (Test-Path -LiteralPath $prefsFile)) { return $null }
    $values = @{}
    foreach ($line in Get-Content -LiteralPath $prefsFile -Encoding utf8) {
        foreach ($key in $prefLabels.Keys) {
            if ($line -match ('^\|\s*' + [regex]::Escape($prefLabels[$key]) + '\s*\|\s*(.*?)\s*\|\s*$')) {
                $values[$key] = $Matches[1]
            }
        }
    }
    return $values
}

function Read-Choice([string]$Label, [string[]]$Choices, [string]$Default) {
    while ($true) {
        $answer = (Read-Host "$Label ($($Choices -join ' / ')) [$Default]").Trim()
        if (-not $answer) { return $Default }
        $match = $Choices | Where-Object { $_ -ieq $answer }
        if ($match) { return $match }
        Write-Host "  Please answer one of: $($Choices -join ', ')."
    }
}

function Read-Trigram([string]$Default) {
    while ($true) {
        $prompt = if ($Default) { "Developer trigram (3 letters) [$Default]" } else { 'Developer trigram (3 letters)' }
        $answer = (Read-Host $prompt).Trim()
        if (-not $answer -and $Default) { return $Default }
        if ($answer -match '^[A-Za-z]{3}$') { return $answer.ToUpperInvariant() }
        Write-Host '  Please enter exactly 3 letters.'
    }
}

function Read-NotesDir([string]$Default) {
    $answer = (Read-Host "Notes folder for AI ticket notes, e.g. <vault>\IA (Enter = $Default)").Trim().Trim('"')
    if (-not $answer) { return $Default }
    return Get-NormalizedPath $answer
}

function Get-PreferencesContent([System.Collections.IDictionary]$Prefs) {
    $rows = foreach ($key in $prefLabels.Keys) { "| $($prefLabels[$key]) | $($Prefs[$key]) |" }
    @(
        '<!-- Generated by VTE-AI-Skills tools/Install.ps1. Re-run it to change these values. -->'
        '# User preferences'
        ''
        "The current user's defaults for the VTE-AI-Skills rules (decisions D16-D20). They apply from the start of every session; the user can override them at any time in the conversation."
        ''
        '| Preference | Value |'
        '|---|---|'
        $rows
        ''
        "VTE-AI-Skills repository: ``$repoRoot``. Paths such as ``guidelines/...`` in the VTE-AI-Skills instructions are relative to it."
        ''
        '- **Language**: default chat language; answer in the language the user writes in. VTE-AI-Skills files stay in English; elsewhere follow the project''s language.'
        '- **Autonomy default**: `step-by-step` (plan, then ask before each step) or `autonomous`. Announce it at session start without waiting for an answer.'
        '- **Worktree commits**: `yes` allows commits only in a dedicated worktree, never pushing; `no` means never commit.'
        '- **Trigram**: used in branch names.'
        '- **Notes folder**: where the AI ticket notes are written (`guidelines/common/notes.md`).'
        '- To change a default, propose the exact edit of this file and apply it only after the user approves it.'
    ) -join "`n"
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
foreach ($dir in $instructions, $prefsDir) {
    if ($dir.Contains(',')) {
        throw "The path '$dir' contains a comma, which $envName uses as separator."
    }
}
if ($NotesDir) { $NotesDir = Get-NormalizedPath $NotesDir }
if ($Trigram) { $Trigram = $Trigram.ToUpperInvariant() }

# --- Skills ------------------------------------------------------------------
# The root (not skills\) is registered: Copilot then lets skills read guidelines\ without asking.
$verb = if ($Uninstall) { 'remove' } else { 'add' }
if ($PSCmdlet.ShouldProcess($repoRoot, "copilot skill $verb")) {
    Write-Host "Skills: copilot skill $verb '$repoRoot'"
    $code = Invoke-Copilot @('skill', $verb, $repoRoot)
    if ($code -ne 0) {
        if ($Uninstall) { Write-Warning "copilot skill remove returned $code (the folder was probably not registered)." }
        else { throw "copilot skill add failed with exit code $code." }
    }
    # Earlier versions registered skills\; drop it so skills are not listed twice.
    $null = Invoke-Copilot @('skill', 'remove', $skillsDir) -Quiet
}

# --- Preferences -------------------------------------------------------------
if ($Uninstall) {
    if ($RemovePreferences -and (Test-Path -LiteralPath $prefsFile)) {
        if ($PSCmdlet.ShouldProcess($prefsFile, 'Delete preferences')) {
            Remove-Item -LiteralPath $prefsFile
            Write-Host "Preferences: deleted '$prefsFile'."
            if (-not (Get-ChildItem -LiteralPath $prefsDir -Force -Recurse -File)) {
                Remove-Item -LiteralPath $prefsDir -Recurse -Force
            }
            else { Write-Host "  '$prefsDir' still holds files (notes?) and was kept." }
        }
    }
    elseif (Test-Path -LiteralPath $prefsFile) {
        Write-Host "Preferences: kept '$prefsFile' (use -RemovePreferences to delete it)."
    }
}
else {
    $current = Read-Preferences
    $given = @{}
    foreach ($key in $prefLabels.Keys) {
        $value = Get-Variable -Name $key -ValueOnly
        if ($PSBoundParameters.ContainsKey($key) -and $value) { $given[$key] = $value }
    }

    $prefs = [ordered]@{}
    foreach ($key in $prefLabels.Keys) {
        $prefs[$key] = if ($given.ContainsKey($key)) { $given[$key] } elseif ($current) { $current[$key] } else { $null }
    }

    $askAll = $false
    if ($current -and $given.Count -eq 0 -and -not $WhatIfPreference) {
        Write-Host "Preferences: current values in '$prefsFile':"
        foreach ($key in $prefLabels.Keys) { Write-Host ("  {0,-17} {1}" -f $prefLabels[$key], $current[$key]) }
        $askAll = (Read-Choice 'Change them?' @('no', 'yes') 'no') -eq 'yes'
    }

    $defaults = @{ Language = 'English'; Autonomy = 'step-by-step'; WorktreeCommits = 'no'; Trigram = ''; NotesDir = $defaultNotesDir }
    foreach ($key in $prefLabels.Keys) {
        if ($given.ContainsKey($key)) { continue }
        if ($prefs[$key] -and -not $askAll) { continue }
        $default = if ($prefs[$key]) { $prefs[$key] } else { $defaults[$key] }
        if ($WhatIfPreference) { $prefs[$key] = $default; continue }
        $prefs[$key] = switch ($key) {
            'Language'        { Read-Choice 'Default chat language' @('English', 'French') $default }
            'Autonomy'        { Read-Choice 'Default autonomy mode' @('step-by-step', 'autonomous') $default }
            'WorktreeCommits' { Read-Choice 'Allow commits in a dedicated worktree (never push)' @('no', 'yes') $default }
            'Trigram'         { Read-Trigram $default }
            'NotesDir'        { Read-NotesDir $default }
        }
    }

    $content = Get-PreferencesContent $prefs
    $existing = if (Test-Path -LiteralPath $prefsFile) { (Get-Content -LiteralPath $prefsFile -Raw -Encoding utf8).TrimEnd("`n") } else { $null }
    if ($content -eq $existing) {
        Write-Host 'Preferences: unchanged.'
    }
    elseif ($PSCmdlet.ShouldProcess($prefsFile, 'Write preferences')) {
        $folder = New-Item -ItemType Directory -Path $prefsDir -Force
        $folder.Attributes = $folder.Attributes -bor [IO.FileAttributes]::Hidden
        [IO.File]::WriteAllText($prefsFile, $content + "`n", [Text.UTF8Encoding]::new($false))
        Write-Host "Preferences: written to '$prefsFile'."
    }

    if (Test-SamePath $prefs.NotesDir $defaultNotesDir) {
        if (-not (Test-Path -LiteralPath $defaultNotesDir) -and $PSCmdlet.ShouldProcess($defaultNotesDir, 'Create notes folder')) {
            New-Item -ItemType Directory -Path $defaultNotesDir -Force | Out-Null
        }
    }
    elseif (-not (Test-Path -LiteralPath $prefs.NotesDir -PathType Container)) {
        Write-Warning "Notes folder '$($prefs.NotesDir)' does not exist (yet)."
    }
}

# --- Instructions ------------------------------------------------------------
$currentDirs = Get-InstructionDirs
$managedDirs = @($instructions, $prefsDir)
$otherDirs   = @($currentDirs | Where-Object { $d = $_; -not ($managedDirs | Where-Object { Test-SamePath $_ $d }) })

if ($Uninstall) {
    if ($otherDirs.Count -eq $currentDirs.Count) {
        Write-Host "Instructions: nothing to remove from $envName."
    }
    elseif ($PSCmdlet.ShouldProcess("$envName (User)", "Remove '$($managedDirs -join "', '")'")) {
        Set-InstructionDirs $otherDirs
        Write-Host "Instructions: removed the repository and preferences folders from $envName."
    }
}
else {
    $missing = @($managedDirs | Where-Object { $m = $_; -not ($currentDirs | Where-Object { Test-SamePath $_ $m }) })
    if ($missing.Count -eq 0) {
        Write-Host "Instructions: already in $envName."
    }
    elseif ($PSCmdlet.ShouldProcess("$envName (User)", "Add '$($missing -join "', '")'")) {
        Set-InstructionDirs (@($currentDirs) + $missing)
        Write-Host "Instructions: added '$($missing -join "', '")' to $envName."
    }
}

# --- Jira (Atlassian MCP server, read-only) ----------------------------------
$jiraAdded = $false
if (-not $Uninstall) {
    $PSNativeCommandUseErrorActionPreference = $false
    $json = & copilot mcp get $atlassianName --json 2>$null
    if ($LASTEXITCODE -ne 0) {
        if ($PSCmdlet.ShouldProcess($atlassianName, "copilot mcp add (read-only tools: $atlassianTools)")) {
            Write-Host "Jira: adding the Atlassian MCP server '$atlassianName' with read-only tools."
            $code = Invoke-Copilot @('mcp', 'add', '--transport', 'http', '--tools', $atlassianTools, $atlassianName, $atlassianUrl)
            if ($code -ne 0) { throw "copilot mcp add failed with exit code $code." }
            $jiraAdded = $true
        }
    }
    else {
        $tools = @((($json -join "`n") | ConvertFrom-Json).$atlassianName.tools)
        $writeTools = @($tools | Where-Object { $_ -eq '*' -or $_ -match '^(executeWrite|executeDestructive|create|edit|transition|addOrEdit|delete)' })
        if ($writeTools.Count -gt 0) {
            Write-Warning "Jira: the existing '$atlassianName' server exposes write tools ($($writeTools -join ', ')). Expected read-only: $atlassianTools"
        }
        else {
            Write-Host "Jira: '$atlassianName' server already configured."
        }
    }
}

# --- Jira sign-in --------------------------------------------------------------
# Copilot CLI has no command-line sign-in for MCP servers: start an interactive session that runs the slash command.
if (-not $Uninstall -and -not $WhatIfPreference) {
    $signInCommand = "copilot -i `"/mcp auth $atlassianName`""
    $signIn = if ($JiraSignIn) { $JiraSignIn }
              else { Read-Choice 'Sign in to Jira now (first time only)?' @('yes', 'no') $(if ($jiraAdded) { 'yes' } else { 'no' }) }
    if ($signIn -eq 'yes' -and [Console]::IsInputRedirected) {
        Write-Warning "Jira: sign-in needs an interactive terminal. Run later: $signInCommand"
    }
    elseif ($signIn -eq 'yes') {
        Write-Host ''
        Write-Host 'Jira: starting Copilot. Sign in with your KUBA Atlassian account in the browser, then type /exit to come back.'
        Write-Host '      If Copilot asks whether to trust the folder, answer Yes.'
        Push-Location $repoRoot
        try { & copilot -i "/mcp auth $atlassianName" }
        finally { Pop-Location }
    }
    else {
        Write-Host "Jira: to sign in later, run: $signInCommand"
    }
}

# --- Summary -----------------------------------------------------------------
if (-not $WhatIfPreference) {
    $final = [Environment]::GetEnvironmentVariable($envName, 'User')
    Write-Host ''
    Write-Host "$envName (User) = $(if ($final) { $final } else { '<not set>' })"
    Write-Host 'Restart your terminal and Copilot CLI, then check with: copilot skill list ; copilot instruction list'
}
