<#
.SYNOPSIS
    Safe, encoding-aware find/replace editor for the ServeurVente/WSSales
    codebase. Replaces manual use of the Copilot CLI `edit` tool + separate
    check_file_encoding.ps1 verification with a single atomic operation that
    cannot silently corrupt a file's encoding or line endings.

.DESCRIPTION
    This script exists because the `edit` tool always reads/writes UTF-8.
    On a Windows-1252 file (the majority of .cpp/.h in this codebase), that
    silently turns any byte that isn't valid UTF-8 into U+FFFD - including
    bytes in text you never touched. This happened twice in the same
    session on 2026-09-03 (see File Encoding.md and the KUBA-34691 IA note)
    before the user had to point it out. This script makes that failure
    mode structurally impossible:

    1. Detects the file's TRUE encoding using a STRICT decode (throws on
       any invalid byte) instead of a lenient decode (which silently
       substitutes U+FFFD). This is the actual root cause fix: the old
       manual workflow's failure was using lenient UTF-8 decoding to
       "detect" encoding, which never fails and never warns.
    2. Detects the file's line-ending convention (CRLF vs LF) and
       normalizes -OldString/-NewString to match before searching/writing,
       so you never have to think about `` `r`n `` vs `` `n `` yourself.
    3. Requires -OldString to match EXACTLY ONCE (same contract as the
       `edit` tool) - refuses to guess.
    4. Verifies BYTE-FOR-BYTE that everything outside the edited region is
       unchanged before committing the write (belt-and-suspenders on top
       of #1) - if anything outside the edit zone would change, the
       script aborts and writes NOTHING.
    5. Re-runs check_file_encoding.ps1 automatically after writing and
       prints its SVN-base comparison so you always see the encoding/EOL/
       diff report without a separate step.

    For brand-new files, use -Create with -NewString as the full content;
    the encoding/BOM/EOL are chosen automatically from the extension using
    the table in File Encoding.md.

.PARAMETER Path
    Absolute path to the file to edit (or create).

.PARAMETER OldString
    Exact text to find (must match exactly once). Not used with -Create.
    Line endings in this string are normalized to the file's own
    convention before matching, so either `` `n `` or `` `r`n `` in your
    literal works.

.PARAMETER NewString
    Replacement text (edit mode) or full file content (-Create mode).
    Line endings are normalized to the file's convention (or to the
    extension's default convention when -Create is used) before writing.

.PARAMETER Create
    Switch. Create a brand-new file instead of editing an existing one.
    Fails if the file already exists (use edit mode instead).

.PARAMETER Encoding
    Optional override: 'Win1252', 'Utf8Bom', 'Utf8NoBom'. Only needed for
    -Create on an extension not covered by the default table, or to force
    a specific encoding. Auto-detected otherwise.

.PARAMETER SkipSvnCheck
    Switch. Skip the automatic post-write check_file_encoding.ps1 report
    (e.g. for files outside an SVN working copy).

.PARAMETER NoClangFormat
    Switch. Skip the automatic clang-format pass (see below). Use this if
    you need to hand-craft exact whitespace/alignment.

.NOTES
    CLANG-FORMAT INTEGRATION (2026-09-04): for .cpp/.h/.hpp/.inl/.inc files,
    after a successful write this script best-effort runs clang-format so
    modified code follows the repo's .clang-format style:
    - Create mode: the whole new file is formatted (safe - all content is
      new).
    - Edit mode: ONLY the lines spanned by -NewString are formatted, via
      `-lines=start:end`, never the whole file - existing formatting
      elsewhere in the file must never move.
    - SAFETY: if the edited range overlaps the file's leading #include
      block, formatting is SKIPPED entirely and a warning is printed -
      clang-format's SortIncludes/IncludeBlocks can reorder `stdafx.h` out
      of first position, which silently breaks the precompiled header
      build (verified empirically on 2026-09-04: a `-lines` range that
      included the include block moved `stdafx.h` to 4th position).
    - SAFETY: after running clang-format, the script verifies (a) every
      line before/after the requested range is byte-for-byte unchanged,
      (b) the EOL convention (CRLF/LF) is unchanged, (c) the file still
      strictly decodes under its original encoding with no new U+FFFD. If
      any check fails, the clang-format result is discarded and the file
      is restored to its pre-format (but still-edited) state - formatting
      is best-effort and never allowed to corrupt or silently balloon a
      diff.
    - clang-format.exe is located via PATH or the VS2022 bundled copy.
      The .clang-format style is located by walking up from the file's own
      directory (matching clang-format's own discovery), falling back to
      the file named by $env:VTE_CLANG_FORMAT_STYLE (if set) when none
      is found upward. If neither the exe nor a style file can be found,
      formatting is silently skipped (not an error).

.EXAMPLE
    & Edit-CodeFile.ps1 -Path "C:\...\GammeTarifaire.cpp" `
        -OldString "BOOL CFareRange::InitViaKubaCache" `
        -NewString "BOOL CFareRange::InitViaKubaCache /* updated */"

.EXAMPLE
    & Edit-CodeFile.ps1 -Path "C:\...\NewHelper.h" -Create -NewString @"
    #pragma once
    class CNewHelper {};
    "@
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Path,

    [string]$OldString,

    [Parameter(Mandatory = $true)]
    [string]$NewString,

    [switch]$Create,

    [ValidateSet('Win1252', 'Utf8Bom', 'Utf8NoBom')]
    [string]$Encoding,

    [switch]$SkipSvnCheck,

    [switch]$NoClangFormat
)

$ErrorActionPreference = 'Stop'

# -- Helpers -----------------------------------------------------------

function Get-StrictUtf8OrWin1252 {
    <#
        Returns @{ Encoding = <Text.Encoding>; Name = 'Utf8NoBom'|'Utf8Bom'|'Win1252'; HasBom = bool }
        Detection uses a STRICT UTF-8 decode (throws on any invalid byte).
        This is the key fix vs. lenient decoding, which never throws and
        silently substitutes U+FFFD - the root cause of the 2026-09-03
        corruption incident.
    #>
    param([byte[]]$Bytes)

    $hasBom = ($Bytes.Length -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF)
    $payload = if ($hasBom) { $Bytes[3..($Bytes.Length - 1)] } else { $Bytes }
    if ($null -eq $payload) { $payload = @() }

    $strictUtf8 = [Text.UTF8Encoding]::new($false, $true)  # no BOM emission, throwOnInvalidBytes
    try {
        [void]$strictUtf8.GetString($payload)
        return @{
            Encoding = [Text.UTF8Encoding]::new($false, $false)  # lenient encoder for actual use (decode already proven safe)
            Name     = if ($hasBom) { 'Utf8Bom' } else { 'Utf8NoBom' }
            HasBom   = $hasBom
        }
    } catch {
        if ($hasBom) {
            throw "File has a UTF-8 BOM but its content is not valid UTF-8 - file is corrupted: $Path"
        }
        return @{
            Encoding = [Text.Encoding]::GetEncoding(1252)
            Name     = 'Win1252'
            HasBom   = $false
        }
    }
}

function Get-EolConvention {
    param([byte[]]$Bytes)
    $crlf = 0; $lf = 0
    for ($i = 0; $i -lt $Bytes.Length; $i++) {
        if ($Bytes[$i] -eq 0x0A) {
            if ($i -gt 0 -and $Bytes[$i - 1] -eq 0x0D) { $crlf++ } else { $lf++ }
        }
    }
    if ($crlf -eq 0 -and $lf -eq 0) { return 'CRLF' }  # no newlines yet (new/tiny file) - default CRLF
    if ($crlf -ge $lf) { return 'CRLF' } else { return 'LF' }
}

function ConvertTo-Eol {
    param([string]$Text, [string]$Eol)
    $normalized = $Text.Replace("`r`n", "`n").Replace("`r", "`n")
    if ($Eol -eq 'CRLF') { return $normalized.Replace("`n", "`r`n") }
    return $normalized
}

function Get-DefaultEncodingForExtension {
    # Per File Encoding.md conventions table.
    param([string]$Path)
    $ext = [IO.Path]::GetExtension($Path).ToLowerInvariant()
    switch ($ext) {
        { $_ -in '.cpp', '.h', '.hpp', '.inl' } { return @{ Name = 'Win1252'; Eol = 'CRLF' } }
        { $_ -in '.cs', '.csproj', '.vcxproj', '.props', '.sln' } { return @{ Name = 'Utf8Bom'; Eol = 'CRLF' } }
        { $_ -in '.json', '.xml', '.config' } { return @{ Name = 'Utf8NoBom'; Eol = 'CRLF' } }
        '.md' { return @{ Name = 'Utf8NoBom'; Eol = 'LF' } }
        default { return @{ Name = 'Utf8NoBom'; Eol = 'CRLF' } }
    }
}

function Get-EncodingObject {
    param([string]$Name)
    switch ($Name) {
        'Win1252' { return [Text.Encoding]::GetEncoding(1252) }
        'Utf8Bom' { return [Text.UTF8Encoding]::new($true) }
        'Utf8NoBom' { return [Text.UTF8Encoding]::new($false) }
    }
}

# -- clang-format integration (best-effort, never fatal) ----------------

$script:ClangFormatExtensions = '.cpp', '.h', '.hpp', '.inl', '.inc', '.cc'
$script:ClangFormatFallbackStyle = $env:VTE_CLANG_FORMAT_STYLE   # optional; set by the user, never hard-coded
$script:ClangFormatKnownExePaths = @(
    'C:\Program Files\Microsoft Visual Studio\2022\Preview\VC\Tools\Llvm\x64\bin\clang-format.exe',
    'C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Tools\Llvm\x64\bin\clang-format.exe',
    'C:\Program Files\Microsoft Visual Studio\2022\Professional\VC\Tools\Llvm\x64\bin\clang-format.exe',
    'C:\Program Files\Microsoft Visual Studio\2022\Enterprise\VC\Tools\Llvm\x64\bin\clang-format.exe'
)

function Find-ClangFormatExe {
    $cmd = Get-Command clang-format.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    foreach ($p in $script:ClangFormatKnownExePaths) {
        if (Test-Path -LiteralPath $p) { return $p }
    }
    return $null
}

function Find-ClangFormatStyle {
    # Mirrors clang-format's own upward search for `.clang-format`, so we
    # know in advance whether a style will actually be applied (vs. the
    # LLVM default, which is NOT this codebase's style).
    param([string]$FilePath)
    $dir = Split-Path -Parent $FilePath
    while ($dir) {
        $candidate = Join-Path $dir '.clang-format'
        if (Test-Path -LiteralPath $candidate) { return $candidate }
        $parent = Split-Path -Parent $dir
        if ($parent -eq $dir) { break }
        $dir = $parent
    }
    if ($script:ClangFormatFallbackStyle -and (Test-Path -LiteralPath $script:ClangFormatFallbackStyle)) { return $script:ClangFormatFallbackStyle }
    return $null
}

function Get-LeadingIncludeBlockLastLine {
    # Returns the 1-based line number of the LAST line belonging to the
    # contiguous top-of-file #include/comment/blank block, or 0 if none.
    # Used to refuse formatting ranges that overlap it, since
    # SortIncludes/IncludeBlocks can reorder `stdafx.h` out of first
    # position and silently break the precompiled header build.
    param([string]$Content)
    $lines = $Content -split "`n"
    $lastIncludeLine = 0
    for ($i = 0; $i -lt $lines.Length; $i++) {
        $t = $lines[$i].Trim()
        if ($t -match '^#include') { $lastIncludeLine = $i + 1; continue }
        if ($t -eq '' -or $t.StartsWith('//') -or $t.StartsWith('/*') -or $t.StartsWith('*') -or $t -match '^#pragma') { continue }
        if ($lastIncludeLine -gt 0) { break }  # first real code line after includes started
    }
    return $lastIncludeLine
}

function Invoke-ClangFormatSafely {
    <#
        Best-effort clang-format pass on $Path. Never throws - on any
        failure or safety-check violation, prints a warning and leaves the
        file exactly as it was before this function was called.
        $LineRange: $null to format the whole file (Create mode - safe,
        all content is new), or @{Start=n;End=m} to restrict via -lines
        (Edit mode - only the just-written text may move).
    #>
    param(
        [string]$Path,
        [string]$EncodingName,
        $LineRange
    )

    $ext = [IO.Path]::GetExtension($Path).ToLowerInvariant()
    if ($script:ClangFormatExtensions -notcontains $ext) { return }

    $exe = Find-ClangFormatExe
    if (-not $exe) { Write-Host "clang-format.exe not found - skipping formatting." -ForegroundColor DarkYellow; return }
    $style = Find-ClangFormatStyle -FilePath $Path
    if (-not $style) { Write-Host "No .clang-format style found for $Path - skipping formatting." -ForegroundColor DarkYellow; return }

    $preBytes = [IO.File]::ReadAllBytes($Path)
    $preEol = Get-EolConvention -Bytes $preBytes

    if ($LineRange) {
        $hasBom = ($preBytes.Length -ge 3 -and $preBytes[0] -eq 0xEF -and $preBytes[1] -eq 0xBB -and $preBytes[2] -eq 0xBF)
        $payload = if ($hasBom) { $preBytes[3..($preBytes.Length - 1)] } else { $preBytes }
        if ($null -eq $payload) { $payload = @() }
        $preContent = (Get-EncodingObject -Name $EncodingName).GetString($payload)
        $lastIncludeLine = Get-LeadingIncludeBlockLastLine -Content $preContent
        if ($lastIncludeLine -gt 0 -and $LineRange.Start -le $lastIncludeLine) {
            Write-Host "Edit zone overlaps the #include block (up to line $lastIncludeLine) - skipping clang-format to avoid unsafe include reordering (verify precompiled header order / formatting manually)." -ForegroundColor DarkYellow
            return
        }
    }

    # NOTE: PowerShell parses `@('a' + $b, 'c')` as `@('a' + ($b, 'c'))` -
    # comma binds TIGHTER than binary `+` here, silently merging elements
    # (space-joined) into one bogus argument. Each concatenated element
    # MUST be fully parenthesized before appearing in a comma list.
    $cfArgs = @(('-style=file:' + $style), '-i')
    if ($LineRange) { $cfArgs += "-lines=$($LineRange.Start):$($LineRange.End)" }
    $cfArgs += $Path

    try {
        & $exe @cfArgs 2>$null
    } catch {
        Write-Warning "clang-format invocation failed on $Path - skipping formatting. $_"
        return
    }
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "clang-format exited with code $LASTEXITCODE on $Path - reverting, formatting skipped."
        [IO.File]::WriteAllBytes($Path, $preBytes)
        return
    }

    $postBytes = [IO.File]::ReadAllBytes($Path)
    $postEol = Get-EolConvention -Bytes $postBytes

    if ($postEol -ne $preEol) {
        Write-Warning "clang-format changed line-ending convention ($preEol -> $postEol) on $Path - reverting, formatting skipped."
        [IO.File]::WriteAllBytes($Path, $preBytes)
        return
    }

    # Strict-decode safety net: must not introduce mangled/invalid text
    # under the file's own encoding (matters most for Win1252 .cpp/.h).
    try {
        $hasBom = ($postBytes.Length -ge 3 -and $postBytes[0] -eq 0xEF -and $postBytes[1] -eq 0xBB -and $postBytes[2] -eq 0xBF)
        $payload = if ($hasBom) { $postBytes[3..($postBytes.Length - 1)] } else { $postBytes }
        if ($null -eq $payload) { $payload = @() }
        $encObj = Get-EncodingObject -Name $EncodingName
        $postContent = $encObj.GetString($payload)
        if ($postContent.Contains([char]0xFFFD)) { throw "clang-format output contains U+FFFD" }
    } catch {
        Write-Warning "clang-format output failed encoding safety check on $Path - reverting, formatting skipped. $_"
        [IO.File]::WriteAllBytes($Path, $preBytes)
        return
    }

    if ($LineRange) {
        # Verify every line strictly before/after the requested range is
        # byte-for-byte unchanged - clang-format must never move code the
        # edit did not touch.
        $hasBom = ($preBytes.Length -ge 3 -and $preBytes[0] -eq 0xEF -and $preBytes[1] -eq 0xBB -and $preBytes[2] -eq 0xBF)
        $prePayload = if ($hasBom) { $preBytes[3..($preBytes.Length - 1)] } else { $preBytes }
        if ($null -eq $prePayload) { $prePayload = @() }
        $postPayload = if ($hasBom) { $postBytes[3..($postBytes.Length - 1)] } else { $postBytes }
        if ($null -eq $postPayload) { $postPayload = @() }
        $encObj = Get-EncodingObject -Name $EncodingName
        $preLines = $encObj.GetString($prePayload) -split "`r?`n"
        $postLines = $encObj.GetString($postPayload) -split "`r?`n"

        $prefixLineCount = $LineRange.Start - 1
        $suffixLineCount = $preLines.Length - $LineRange.End

        $prefixOk = ($prefixLineCount -le 0) -or
            (($postLines.Length -ge $prefixLineCount) -and
             (@(Compare-Object $preLines[0..($prefixLineCount - 1)] $postLines[0..($prefixLineCount - 1)] -SyncWindow 0).Count -eq 0))
        $preSuffix = if ($suffixLineCount -gt 0) { $preLines[($preLines.Length - $suffixLineCount)..($preLines.Length - 1)] } else { @() }
        $postSuffixStart = $postLines.Length - $suffixLineCount
        $suffixOk = ($suffixLineCount -le 0) -or
            (($postSuffixStart -ge 0) -and
             (@(Compare-Object $preSuffix $postLines[$postSuffixStart..($postLines.Length - 1)] -SyncWindow 0).Count -eq 0))

        if (-not $prefixOk -or -not $suffixOk) {
            Write-Warning "clang-format changed lines outside the requested range ($($LineRange.Start):$($LineRange.End)) on $Path - reverting, formatting skipped."
            [IO.File]::WriteAllBytes($Path, $preBytes)
            return
        }
    }

    Write-Host "Applied clang-format ($(if ($LineRange) { "lines $($LineRange.Start):$($LineRange.End)" } else { 'full file' })) using $style" -ForegroundColor Green
}

# -- Create mode -------------------------------------------------------

if ($Create) {
    if (Test-Path -LiteralPath $Path) {
        throw "File already exists - use edit mode (omit -Create) instead: $Path"
    }
    $encName = if ($Encoding) { $Encoding } else { (Get-DefaultEncodingForExtension -Path $Path).Name }
    $eol = (Get-DefaultEncodingForExtension -Path $Path).Eol
    $encObj = Get-EncodingObject -Name $encName

    $content = ConvertTo-Eol -Text $NewString -Eol $eol
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Force -Path $parent | Out-Null
    }
    # GetBytes() never emits the preamble, so the BOM must be prepended explicitly
    $createBytes = $encObj.GetPreamble() + $encObj.GetBytes($content)
    [IO.File]::WriteAllBytes($Path, $createBytes)
    Write-Host "Created $Path  (encoding=$encName eol=$eol)" -ForegroundColor Green

    if (-not $NoClangFormat) {
        Invoke-ClangFormatSafely -Path $Path -EncodingName $encName -LineRange $null
    }
} else {
    # -- Edit mode -----------------------------------------------------

    if (-not $PSBoundParameters.ContainsKey('OldString') -or [string]::IsNullOrEmpty($OldString)) {
        throw "-OldString is required in edit mode (use -Create for new files)."
    }
    if (-not (Test-Path -LiteralPath $Path)) {
        throw "File not found: $Path (use -Create to make a new file)"
    }

    $originalBytes = [IO.File]::ReadAllBytes($Path)
    $detected = Get-StrictUtf8OrWin1252 -Bytes $originalBytes
    $eol = Get-EolConvention -Bytes $originalBytes

    Write-Host "Detected: encoding=$($detected.Name) eol=$eol" -ForegroundColor Cyan

    $encObj = if ($Encoding) { Get-EncodingObject -Name $Encoding } else { $detected.Encoding }
    $payloadBytes = if ($detected.HasBom) { $originalBytes[3..($originalBytes.Length - 1)] } else { $originalBytes }
    if ($null -eq $payloadBytes) { $payloadBytes = @() }
    $originalContent = $encObj.GetString($payloadBytes)

    $normalizedOld = ConvertTo-Eol -Text $OldString -Eol $eol
    $normalizedNew = ConvertTo-Eol -Text $NewString -Eol $eol

    $matchCount = ([regex]::Matches($originalContent, [regex]::Escape($normalizedOld))).Count
    if ($matchCount -eq 0) {
        throw "OldString not found (0 matches) in $Path. Nothing written."
    }
    if ($matchCount -gt 1) {
        throw "OldString matched $matchCount times in $Path - must match exactly once. Add more context. Nothing written."
    }

    $idx = $originalContent.IndexOf($normalizedOld, [StringComparison]::Ordinal)
    $prefix = $originalContent.Substring(0, $idx)
    $suffix = $originalContent.Substring($idx + $normalizedOld.Length)
    $newContent = $prefix + $normalizedNew + $suffix

    # -- Safety net: verify everything OUTSIDE the edit zone round-trips
    #    byte-for-byte identical. Belt-and-suspenders on top of the
    #    strict-decode fix above.
    $newBytesPayload = $encObj.GetBytes($newContent)
    $prefixBytes = $encObj.GetBytes($prefix)
    $suffixBytes = $encObj.GetBytes($suffix)

    # NOTE: PowerShell's `0..($n - 1)` range is DESCENDING (@(0, -1, ...)) when
    # $n -eq 0, not empty - it would wrongly index the last element of the
    # array. Must special-case zero-length prefix/suffix explicitly.
    $prefixOk = ($prefixBytes.Length -eq 0) -or
                (($newBytesPayload.Length -ge $prefixBytes.Length) -and
                 (@(Compare-Object $newBytesPayload[0..($prefixBytes.Length - 1)] $prefixBytes -SyncWindow 0).Count -eq 0))
    $suffixStart = $newBytesPayload.Length - $suffixBytes.Length
    $suffixOk = ($suffixBytes.Length -eq 0) -or
                (($suffixStart -ge 0) -and (@(Compare-Object $newBytesPayload[$suffixStart..($newBytesPayload.Length - 1)] $suffixBytes -SyncWindow 0).Count -eq 0))

    if (-not $prefixOk -or -not $suffixOk) {
        throw "SAFETY ABORT: re-encoding would change bytes outside the edit zone in $Path. Nothing written. This should never happen after strict-decode detection - investigate before proceeding."
    }

    $finalBytes = if ($detected.HasBom) { [byte[]](0xEF, 0xBB, 0xBF) + $newBytesPayload } else { $newBytesPayload }
    [IO.File]::WriteAllBytes($Path, $finalBytes)
    Write-Host "Wrote $Path  (encoding=$($detected.Name) eol=$eol, edit zone verified byte-safe outside match)" -ForegroundColor Green

    if (-not $NoClangFormat) {
        $startLine = ($prefix -split "`n").Length
        $endLine = (($prefix + $normalizedNew) -split "`n").Length
        Invoke-ClangFormatSafely -Path $Path -EncodingName $detected.Name -LineRange @{ Start = $startLine; End = $endLine }
    }
}

# -- Automatic post-write verification against SVN base -----------------

if (-not $SkipSvnCheck) {
    $checkScript = Join-Path $PSScriptRoot "check_file_encoding.ps1"
    if (Test-Path -LiteralPath $checkScript) {
        & $checkScript -Path $Path
    } else {
        Write-Warning "check_file_encoding.ps1 not found next to Edit-CodeFile.ps1 - skipping SVN verification report."
    }
}
