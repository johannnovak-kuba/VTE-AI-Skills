<#
.SYNOPSIS
    Builds ServeurVente / WSSales (SaleServer.sln) for x86 and runs its unit
    tests, printing only errors, unexpected warnings and totals.

.DESCRIPTION
    - Refuses to build while an IIS Express process runs on the checkout
      (it locks the native DLLs and the build silently keeps stale binaries).
    - Finds Visual Studio with vswhere: the first installation (prereleases
      included) that has the C++ toolset of the solution's .vcxproj (v143).
    - Loads vcvars64.bat into the environment, runs MSBuild with
      Platform=x86, and writes the full log to %TEMP%\kuba-wssales-build\.
    - -Test runs the solution's *.Test projects with vstest.console from a
      COPY of their output folder in %TEMP%, whose .dll.config disables the
      Debug.Assert dialog (assertuienabled=false) and logs the asserts instead.
      Counts come from the TRX file (the console output is localized).
    The script writes nothing to the checkout except the MSBuild outputs.

.PARAMETER Path
    Checkout folder holding SaleServer.sln (default: current folder).

.PARAMETER Configuration
    Debug (default), Release, Debug REST or Release REST.

.PARAMETER Target
    One solution target instead of the whole solution, e.g.
    Vix_Service_Sale_Core (dots become underscores).

.PARAMETER Rebuild
    Rebuild instead of an incremental build.

.PARAMETER Test
    Run the unit tests after the build.

.PARAMETER NoBuild
    With -Test: run the tests on the existing binaries, without building.

.PARAMETER TestFilter
    vstest /TestCaseFilter expression, e.g. "FullyQualifiedName~CancelOrder".

.PARAMETER VsPath
    Visual Studio installation folder, instead of the vswhere choice.

.PARAMETER DryRun
    Print the checks, the chosen Visual Studio and the commands; run nothing.

.NOTES
    Exit codes: 0 OK, 1 build failed, 2 refused or setup error, 3 tests failed
    or no test result.
#>
[CmdletBinding()]
param(
    [string]$Path = (Get-Location).Path,
    [ValidateSet('Debug', 'Release', 'Debug REST', 'Release REST')]
    [string]$Configuration = 'Debug',
    [string]$Target,
    [switch]$Rebuild,
    [switch]$Test,
    [switch]$NoBuild,
    [string]$TestFilter,
    [string]$VsPath,
    [switch]$DryRun
)

$ErrorActionPreference = 'Continue'
$NoiseCodes = @('LNK4075', 'LNK4099', 'C4996', 'C4793', 'MSB3270', 'MSB3247')
$MaxListed = 40

function Write-Line([string]$Text, [string]$Color = 'Gray') { Write-Host $Text -ForegroundColor $Color }
function Format-Duration([TimeSpan]$Span) { '{0}m{1:00}s' -f [int][Math]::Floor($Span.TotalMinutes), $Span.Seconds }

if ($NoBuild -and -not $Test) { Write-Line '-NoBuild needs -Test.' Red; exit 2 }

# -- checkout ------------------------------------------------------------------
if (-not (Test-Path -LiteralPath $Path)) { Write-Line "Folder not found: $Path" Red; exit 2 }
$root = (Resolve-Path -LiteralPath $Path).ProviderPath.TrimEnd('\')
$sln = Join-Path $root 'SaleServer.sln'
if (-not (Test-Path -LiteralPath $sln)) { Write-Line "SaleServer.sln not found in $root" Red; exit 2 }
$slnText = [IO.File]::ReadAllText($sln)

$work = Join-Path $env:TEMP 'kuba-wssales-build'
New-Item -ItemType Directory -Path $work -Force | Out-Null
Get-ChildItem -LiteralPath $work -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) } |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
$base = Join-Path $work ('{0}-{1}' -f (Split-Path $root -Leaf), (Get-Date -Format 'yyyyMMdd-HHmmss'))

# -- IIS Express on this checkout ---------------------------------------------
$iis = @(Get-CimInstance Win32_Process -Filter "Name='iisexpress.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -and $_.CommandLine.IndexOf($root + '\', [StringComparison]::OrdinalIgnoreCase) -ge 0 })
if ($iis.Count -gt 0 -and -not $NoBuild) {
    Write-Line 'IIS Express runs on this checkout: it locks the native DLLs and the build would keep stale binaries.' Yellow
    Write-Line 'Stop it by PID (Stop-Process -Id <PID>); ask the user first if you did not start it.' Yellow
    foreach ($p in $iis) { Write-Line ('  PID {0}: {1}' -f $p.ProcessId, $p.CommandLine) Yellow }
    if (-not $DryRun) { exit 2 }
}

# -- Visual Studio ------------------------------------------------------------
$toolset = $null
foreach ($m in [regex]::Matches($slnText, '"([^"]+\.vcxproj)"')) {
    $proj = Join-Path $root $m.Groups[1].Value
    if (Test-Path -LiteralPath $proj) {
        $ts = [regex]::Match([IO.File]::ReadAllText($proj), '<PlatformToolset>([^<]+)</PlatformToolset>')
        if ($ts.Success) { $toolset = $ts.Groups[1].Value; break }
    }
}

function Test-Toolset([string]$Vs) {
    if (-not $toolset) { return $true }
    $vcDirs = Get-ChildItem -LiteralPath (Join-Path $Vs 'MSBuild\Microsoft\VC') -Directory -ErrorAction SilentlyContinue
    foreach ($d in $vcDirs) {
        if (Test-Path -LiteralPath (Join-Path $d.FullName "Platforms\Win32\PlatformToolsets\$toolset")) { return $true }
    }
    return $false
}

if ($VsPath) {
    $vs = $VsPath.TrimEnd('\')
    if (-not (Test-Toolset $vs)) { Write-Line "Toolset $toolset not found in $vs" Red; exit 2 }
} else {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path -LiteralPath $vswhere)) { Write-Line "vswhere.exe not found: $vswhere" Red; exit 2 }
    $all = @(& $vswhere -all -prerelease -products * -requires Microsoft.Component.MSBuild -property installationPath)
    $vs = $all | Where-Object { Test-Toolset $_ } | Select-Object -First 1
    if (-not $vs) { Write-Line ("No Visual Studio installation has toolset {0}. Found: {1}" -f $toolset, ($all -join '; ')) Red; exit 2 }
}
$vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat'
$msbuild = Join-Path $vs 'MSBuild\Current\Bin\amd64\MSBuild.exe'
if (-not (Test-Path -LiteralPath $msbuild)) { $msbuild = Join-Path $vs 'MSBuild\Current\Bin\MSBuild.exe' }
$vstest = Join-Path $vs 'Common7\IDE\CommonExtensions\Microsoft\TestWindow\vstest.console.exe'
foreach ($f in @($vcvars, $msbuild)) { if (-not (Test-Path -LiteralPath $f)) { Write-Line "Not found: $f" Red; exit 2 } }

# -- MSBuild command ----------------------------------------------------------
if ($Target) { $targetArg = if ($Rebuild) { "/t:${Target}:Rebuild" } else { "/t:$Target" } }
elseif ($Rebuild) { $targetArg = '/t:Rebuild' } else { $targetArg = '/t:Build' }
$buildLog = "$base-build.log"
$msArgs = @($sln, "/p:Configuration=$Configuration", '/p:Platform=x86', $targetArg, '/m', '/nologo',
    '/noconsolelogger', "/flp:LogFile=$buildLog;Verbosity=minimal;Encoding=UTF-8")

# -- test assemblies (projects named *.Test in the solution) -----------------
function Get-TestAssemblies {
    $result = @()
    $rx = 'Project\("\{[^}]+\}"\)\s*=\s*"([^"]+\.Test)",\s*"([^"]+\.csproj)",\s*"(\{[^}]+\})"'
    foreach ($m in [regex]::Matches($slnText, $rx)) {
        $projPath = Join-Path $root $m.Groups[2].Value
        if (-not (Test-Path -LiteralPath $projPath)) { continue }
        $cfg = [regex]::Match($slnText, [regex]::Escape($m.Groups[3].Value) + '\.' + [regex]::Escape($Configuration) + '\|x86\.ActiveCfg\s*=\s*([^|\r\n]+)\|')
        $projCfg = if ($cfg.Success) { $cfg.Groups[1].Value.Trim() } else { $Configuration }
        $projText = [IO.File]::ReadAllText($projPath)
        $asm = [regex]::Match($projText, '<AssemblyName>([^<]+)</AssemblyName>')
        $asmName = if ($asm.Success) { $asm.Groups[1].Value } else { $m.Groups[1].Value }
        $outPath = $null
        $pgRx = '(?s)<PropertyGroup[^>]*Condition="[^"]*''' + [regex]::Escape($projCfg) + '\|[^"]*"[^>]*>(.*?)</PropertyGroup>'
        foreach ($pg in [regex]::Matches($projText, $pgRx)) {
            $o = [regex]::Match($pg.Groups[1].Value, '<OutputPath>([^<]+)</OutputPath>')
            if ($o.Success) { $outPath = $o.Groups[1].Value; break }
        }
        if (-not $outPath) { $outPath = "bin\$projCfg\" }
        $dir = [IO.Path]::GetFullPath((Join-Path (Split-Path $projPath) $outPath))
        $result += [pscustomobject]@{ Name = $m.Groups[1].Value; Dir = $dir.TrimEnd('\'); Dll = "$asmName.dll" }
    }
    return $result
}
$testAssemblies = @()
if ($Test) {
    $testAssemblies = @(Get-TestAssemblies)
    if ($testAssemblies.Count -eq 0) { Write-Line 'No *.Test project found in SaleServer.sln.' Red; exit 2 }
    if (-not (Test-Path -LiteralPath $vstest)) { Write-Line "Not found: $vstest" Red; exit 2 }
}

Write-Line ("Checkout: {0} | {1}|x86 {2} | VS: {3} (toolset {4})" -f $root, $Configuration, $(if ($NoBuild) { '(no build)' } else { $targetArg }), $vs, $toolset)
if ($DryRun) {
    Write-Line "vcvars : $vcvars"
    Write-Line ('msbuild: "{0}" {1}' -f $msbuild, (($msArgs | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '))
    foreach ($t in $testAssemblies) { Write-Line ('tests  : {0}\{1} (run from a copy in {2})' -f $t.Dir, $t.Dll, $work) }
    Write-Line 'Dry run: nothing executed.' Cyan
    exit 0
}

# -- environment from vcvars64.bat --------------------------------------------
$saved = @{}
Get-ChildItem Env: | ForEach-Object { $saved[$_.Name] = $_.Value }
$envFile = "$base-env.txt"
& $env:ComSpec /u /c "call `"$vcvars`" >nul 2>&1 && set > `"$envFile`""
if (-not (Test-Path -LiteralPath $envFile)) { Write-Line "vcvars64.bat failed: $vcvars" Red; exit 2 }
$vcEnv = @{}
foreach ($line in ([IO.File]::ReadAllText($envFile, [Text.Encoding]::Unicode) -split "`r?`n")) {
    $i = $line.IndexOf('=')
    if ($i -gt 0) { $vcEnv[$line.Substring(0, $i)] = $line.Substring($i + 1) }
}
Remove-Item -LiteralPath $envFile -Force -ErrorAction SilentlyContinue
if (-not $vcEnv.ContainsKey('VCToolsInstallDir')) { Write-Line "vcvars64.bat did not set up the C++ environment: $vcvars" Red; exit 2 }

function Use-VcEnv {
    foreach ($k in $vcEnv.Keys) { [Environment]::SetEnvironmentVariable($k, $vcEnv[$k], 'Process') }
}
function Restore-Env {
    foreach ($k in @(Get-ChildItem Env: | ForEach-Object Name)) {
        if (-not $saved.ContainsKey($k)) { [Environment]::SetEnvironmentVariable($k, $null, 'Process') }
    }
    foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k], 'Process') }
}

$exitCode = 0

# -- build --------------------------------------------------------------------
if (-not $NoBuild) {
    $sw = [Diagnostics.Stopwatch]::StartNew()
    try { Use-VcEnv; & $msbuild @msArgs *> $null; $buildExit = $LASTEXITCODE } finally { Restore-Env }
    $sw.Stop()

    $lines = @()
    if (Test-Path -LiteralPath $buildLog) { $lines = [IO.File]::ReadAllLines($buildLog) }
    $clean = $lines | ForEach-Object { ($_ -replace '^\s*\d+>', '').Trim() }
    $errors = @($clean | Where-Object { $_ -match '(?i)\b(?:fatal\s+)?(?:error|erreur)\s+[A-Z]{1,4}\d{3,5}\b' } | Select-Object -Unique)
    $warnLines = @($clean | Where-Object { $_ -match '(?i)\b(?:warning|avertissement)\s+[A-Z]{1,4}\d{3,5}\b' } | Select-Object -Unique)
    $warnCodes = $warnLines | ForEach-Object { ([regex]::Match($_, '(?i)\b(?:warning|avertissement)\s+([A-Z]{1,4}\d{3,5})\b')).Groups[1].Value.ToUpper() }
    $groups = @($warnCodes | Group-Object | Sort-Object Count -Descending)
    $noise = @($groups | Where-Object { $NoiseCodes -contains $_.Name })
    $other = @($groups | Where-Object { $NoiseCodes -notcontains $_.Name })
    $outputs = @($clean | Where-Object { $_ -match ' -> ' }).Count

    $ok = ($buildExit -eq 0 -and $errors.Count -eq 0)
    Write-Line ('Build: {0} (exit {1}) in {2}' -f $(if ($ok) { 'OK' } else { 'FAILED' }), $buildExit, (Format-Duration $sw.Elapsed)) $(if ($ok) { 'Green' } else { 'Red' })
    Write-Line ('Errors: {0}' -f $errors.Count) $(if ($errors.Count) { 'Red' } else { 'Gray' })
    $errors | Select-Object -First $MaxListed | ForEach-Object { Write-Line "  $_" Red }
    if ($errors.Count -gt $MaxListed) { Write-Line ('  (+{0} more, see the log)' -f ($errors.Count - $MaxListed)) Red }
    $fmt = { param($g) ($g | ForEach-Object { '{0} x{1}' -f $_.Name, $_.Count }) -join ', ' }
    $otherCount = ($other | Measure-Object Count -Sum).Sum
    $noiseCount = ($noise | Measure-Object Count -Sum).Sum
    Write-Line ('Warnings: {0} other ({1}); {2} known noise ({3})' -f [int]$otherCount, (& $fmt $other), [int]$noiseCount, (& $fmt $noise))
    Write-Line "Outputs: $outputs '->' lines"

    $all = $errors -join "`n"
    if ($all -match 'MSB3030' -and $all -match '\.bmf') {
        Write-Line 'Hint: MSB3030 on bin\Mapping\*.bmf: the build deleted tracked .bmf files that the .csproj still lists (older branches). Propose "svn revert" of those files to the user, then build again. Do not trust this build.' Yellow
    }
    if ($all -match 'MSB3027|MSB3021') {
        Write-Line 'Hint: MSB3027/MSB3021: a process locks an output DLL (IIS Express, w3wp, a test host, the VS debugger). Find it, stop it by PID (ask the user if you did not start it), build again.' Yellow
    }
    if (-not $ok -and $errors.Count -eq 0) { Write-Line 'Hint: MSBuild failed without a parsed error: read the log.' Yellow }
    Write-Line "Log: $buildLog"
    if (-not $ok) { exit 1 }
}

# -- tests --------------------------------------------------------------------
if ($Test) {
    foreach ($t in $testAssemblies) {
        $src = Join-Path $t.Dir $t.Dll
        if (-not (Test-Path -LiteralPath $src)) { Write-Line "Test assembly not built: $src" Red; $exitCode = 3; continue }
        Write-Line ('Test assembly: {0} (built {1:yyyy-MM-dd HH:mm})' -f $src, (Get-Item -LiteralPath $src).LastWriteTime)

        $runDir = "$base-$($t.Name)"
        $copy = Join-Path $runDir 'bin'
        $results = Join-Path $runDir 'results'
        $assertLog = Join-Path $runDir 'asserts.log'
        $testLog = Join-Path $runDir 'vstest.log'
        New-Item -ItemType Directory -Path $copy, $results -Force | Out-Null
        & robocopy $t.Dir $copy /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NP *> $null
        if ($LASTEXITCODE -ge 8) { Write-Line "Copy of $($t.Dir) failed (robocopy $LASTEXITCODE)" Red; $exitCode = 3; continue }

        # Debug.Assert would open a modal dialog and block the run: log it instead.
        $cfgFile = Join-Path $copy "$($t.Dll).config"
        $xml = New-Object Xml.XmlDocument
        if (Test-Path -LiteralPath $cfgFile) { $xml.Load($cfgFile) } else { $xml.LoadXml('<?xml version="1.0" encoding="utf-8"?><configuration/>') }
        $diag = $xml.DocumentElement.SelectSingleNode('system.diagnostics')
        if (-not $diag) { $diag = $xml.DocumentElement.AppendChild($xml.CreateElement('system.diagnostics')) }
        $assert = $diag.SelectSingleNode('assert')
        if (-not $assert) { $assert = $diag.AppendChild($xml.CreateElement('assert')) }
        $assert.SetAttribute('assertuienabled', 'false')
        $assert.SetAttribute('logfilename', $assertLog)
        $xml.Save($cfgFile)

        $settings = Join-Path $runDir 'test.runsettings'
        [IO.File]::WriteAllText($settings, ('<?xml version="1.0" encoding="utf-8"?><RunSettings><RunConfiguration>' +
            '<TargetPlatform>x86</TargetPlatform><TestSessionTimeout>900000</TestSessionTimeout></RunConfiguration></RunSettings>'))
        $vsArgs = @((Join-Path $copy $t.Dll), "/Settings:$settings", "/ResultsDirectory:$results", "/logger:trx;LogFileName=$($t.Name).trx")
        if ($TestFilter) { $vsArgs += "/TestCaseFilter:$TestFilter" }

        $sw = [Diagnostics.Stopwatch]::StartNew()
        try { Use-VcEnv; & $vstest @vsArgs *> $testLog } finally { Restore-Env }
        $sw.Stop()
        Remove-Item -LiteralPath $copy -Recurse -Force -ErrorAction SilentlyContinue

        $trxFile = Join-Path $results "$($t.Name).trx"
        if (-not (Test-Path -LiteralPath $trxFile)) {
            Write-Line ('Tests {0}: no result after {1} (crash or timeout). Log: {2}' -f $t.Name, (Format-Duration $sw.Elapsed), $testLog) Red
            $exitCode = 3; continue
        }
        [xml]$trx = [IO.File]::ReadAllText($trxFile)
        $c = $trx.TestRun.ResultSummary.Counters
        $failed = [int]$c.failed + [int]$c.error + [int]$c.timeout + [int]$c.aborted
        $testsOk = ($failed -eq 0 -and [int]$c.executed -gt 0)
        Write-Line ('Tests {0}: {1} - passed {2}/{3}, failed {4}, not executed {5}, in {6}' -f $t.Name,
            $(if ($testsOk) { 'OK' } else { 'FAILED' }), $c.passed, $c.total, $failed, $c.notExecuted, (Format-Duration $sw.Elapsed)) $(if ($testsOk) { 'Green' } else { 'Red' })
        $bad = @($trx.TestRun.Results.UnitTestResult | Where-Object { $_.outcome -ne 'Passed' -and $_.outcome -ne 'NotExecuted' })
        foreach ($r in ($bad | Select-Object -First $MaxListed)) {
            $msg = ''
            if ($r.Output -and $r.Output.ErrorInfo -and $r.Output.ErrorInfo.Message) { $msg = (([string]$r.Output.ErrorInfo.Message) -split "`r?`n")[0] }
            Write-Line ('  {0} [{1}] {2}' -f $r.testName, $r.outcome, $msg) Red
        }
        if (Test-Path -LiteralPath $assertLog) {
            $asserts = @()
            $logLines = [IO.File]::ReadAllLines($assertLog)
            # Each entry starts with two "----" header lines (localized), then the short message.
            for ($i = 0; $i -lt $logLines.Count - 2; $i++) {
                if ($logLines[$i] -match '^----' -and $logLines[$i + 1] -match '^----') { $asserts += $logLines[$i + 2].Trim(); $i += 2 }
            }
            $asserts = @($asserts | Group-Object | ForEach-Object { '{0} (x{1})' -f $_.Name, $_.Count })
            Write-Line ('Debug.Assert hit (dialog suppressed): {0}' -f $(if ($asserts.Count) { $asserts -join '; ' } else { 'see the log' })) Yellow
            Write-Line "  Assert log: $assertLog" Yellow
        }
        Write-Line "  TRX: $trxFile"
        if (-not $testsOk) { $exitCode = 3 }
    }
}

exit $exitCode
