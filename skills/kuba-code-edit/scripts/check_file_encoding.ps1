<#
.SYNOPSIS
    Checks file encoding, line endings, and diacritical characters.
    Compares the working copy against the pristine SVN base to detect
    encoding drift or corruption introduced by an edit.

.DESCRIPTION
    Designed for the WSSales / ServeurVente codebase where .cpp/.h files
    may use either Windows-1252 (single-byte: E9 = e-acute) or UTF-8 without
    BOM (multi-byte: C3 A9 = e-acute). The script detects which convention a
    file follows and flags any inconsistency.

    Checks performed:
    - BOM detection (UTF-8 BOM = EF BB BF)
    - Line-ending census (CRLF vs LF vs bare CR)
    - Full diacritical/high-byte inventory with Win1252 vs UTF-8
      classification
    - Encoding convention determination (Win1252 / UTF-8 / Mixed / None)
    - SVN base comparison (if svn is available and file is versioned):
      * Encoding convention drift
      * Line-ending changes
      * High-byte histogram delta
      * Byte-level diff summary (pre-edit, edit zone, post-edit)
    - U+FFFD replacement character detection (corruption marker)

.PARAMETER Path
    One or more file paths to check. Accepts pipeline input.
    Supports wildcards.

.PARAMETER CompareSvn
    Compare with SVN BASE revision. Default: $true when svn is available.

.PARAMETER ShowContext
    For each diacritical byte found, show surrounding text context.
    Default: $false (summary only).

.PARAMETER Verbose
    Extra detail in output.

.EXAMPLE
    .\check_file_encoding.ps1 SaleServer.cpp
    # Quick check of one file

.EXAMPLE
    Get-ChildItem *.cpp | .\check_file_encoding.ps1
    # Batch check all .cpp in current folder

.EXAMPLE
    .\check_file_encoding.ps1 SaleServer.cpp -ShowContext
    # Show text context around each diacritical character

.EXAMPLE
    .\check_file_encoding.ps1 SaleServer.cpp -CompareSvn:$false
    # Skip SVN comparison
#>

[CmdletBinding()]
param(
    [Parameter(Position=0)]
    [string[]]$Path,

    [switch]$CompareSvn = $true,
    [switch]$ShowContext
)

# -- Diacritical character tables -------------------------------------

# Win1252 single-byte -> Unicode name mapping (bytes 0x80-0xFF that are
# common French/Western European diacritics or symbols)
$Win1252Map = @{
    # C0 Controls and Latin-1 Supplement (lowercase accented)
    0xE0 = "a grave"
    0xE1 = "a acute"
    0xE2 = "a circumflex"
    0xE3 = "a tilde"
    0xE4 = "a diaeresis"
    0xE5 = "a ring"
    0xE6 = "ae ligature"
    0xE7 = "c cedilla"
    0xE8 = "e grave"
    0xE9 = "e acute"
    0xEA = "e circumflex"
    0xEB = "e diaeresis"
    0xEC = "i grave"
    0xED = "i acute"
    0xEE = "i circumflex"
    0xEF = "i diaeresis"
    0xF0 = "eth"
    0xF1 = "n tilde"
    0xF2 = "o grave"
    0xF3 = "o acute"
    0xF4 = "o circumflex"
    0xF5 = "o tilde"
    0xF6 = "o diaeresis"
    0xF8 = "o stroke"
    0xF9 = "u grave"
    0xFA = "u acute"
    0xFB = "u circumflex"
    0xFC = "u diaeresis"
    0xFD = "y acute"
    0xFF = "y diaeresis"

    # Uppercase accented
    0xC0 = "A grave"
    0xC1 = "A acute"
    0xC2 = "A circumflex"
    0xC4 = "A diaeresis"
    0xC5 = "A ring"
    0xC6 = "AE ligature"
    0xC7 = "C cedilla"
    0xC8 = "E grave"
    0xC9 = "E acute"
    0xCA = "E circumflex"
    0xCB = "E diaeresis"
    0xCC = "I grave"
    0xCD = "I acute"
    0xCE = "I circumflex"
    0xCF = "I diaeresis"
    0xD1 = "N tilde"
    0xD2 = "O grave"
    0xD3 = "O acute"
    0xD4 = "O circumflex"
    0xD6 = "O diaeresis"
    0xD9 = "U grave"
    0xDA = "U acute"
    0xDB = "U circumflex"
    0xDC = "U diaeresis"

    # Win1252-specific (not in ISO-8859-1)
    0x80 = "euro sign"
    0x85 = "ellipsis"
    0x8A = "S caron"
    0x8E = "Z caron"
    0x92 = "right single quote"
    0x93 = "left double quote"
    0x94 = "right double quote"
    0x95 = "bullet"
    0x96 = "en dash"
    0x97 = "em dash"
    0x99 = "trademark"
    0x9A = "s caron"
    0x9E = "z caron"

    # Symbols
    0xA0 = "NBSP"
    0xA9 = "copyright"
    0xAB = "left guillemet"
    0xB0 = "degree"
    0xBB = "right guillemet"
}

# UTF-8 two-byte sequences: lead C2/C3 + continuation 80-BF
# C2 80-BF -> U+0080-U+00BF (control chars, NBSP, symbols)
# C3 80-BF -> U+00C0-U+00FF (Latin-1 accented letters)
$Utf8DiacriticMap = @{
    # C3 xx -> lowercase accented (most common in French source)
    "C3A0" = "a grave"
    "C3A1" = "a acute"
    "C3A2" = "a circumflex"
    "C3A3" = "a tilde"
    "C3A4" = "a diaeresis"
    "C3A7" = "c cedilla"
    "C3A8" = "e grave"
    "C3A9" = "e acute"
    "C3AA" = "e circumflex"
    "C3AB" = "e diaeresis"
    "C3AE" = "i circumflex"
    "C3AF" = "i diaeresis"
    "C3B4" = "o circumflex"
    "C3B6" = "o diaeresis"
    "C3B9" = "u grave"
    "C3BB" = "u circumflex"
    "C3BC" = "u diaeresis"

    # C3 xx -> uppercase accented
    "C380" = "A grave"
    "C389" = "E acute"
    "C388" = "E grave"
    "C38A" = "E circumflex"
    "C38E" = "I circumflex"
    "C394" = "O circumflex"

    # C2 xx -> symbols
    "C2A0" = "NBSP"
    "C2A9" = "copyright"
    "C2AB" = "left guillemet"
    "C2B0" = "degree"
    "C2BB" = "right guillemet"
}

# -- Helper functions -------------------------------------------------

function Get-ByteContext {
    <# Returns a text snippet around a byte position for display. #>
    param([byte[]]$Bytes, [int]$Position, [int]$Radius = 30)

    $enc = [Text.Encoding]::GetEncoding(1252)
    $start = [Math]::Max(0, $Position - $Radius)
    $end   = [Math]::Min($Bytes.Length, $Position + $Radius)
    $len   = $end - $start

    $text = $enc.GetString($Bytes, $start, $len)
    # Replace control chars for display
    $text = $text -replace '[\x00-\x08\x0B\x0C\x0E-\x1F]', '.'
    $text = $text -replace "`r", ''
    $text = $text -replace "`n", '\n'
    $text = $text -replace "`t", '->'
    return $text
}

function Get-LineNumber {
    <# Returns the 1-based line number for a byte position. #>
    param([byte[]]$Bytes, [int]$Position)
    $line = 1
    for ($i = 0; $i -lt $Position -and $i -lt $Bytes.Length; $i++) {
        if ($Bytes[$i] -eq 0x0A) { $line++ }
    }
    return $line
}

function Measure-FileEncoding {
    <#
    .SYNOPSIS
        Analyses a byte array and returns an encoding report object.
    #>
    param([byte[]]$Bytes, [string]$Label = "File")

    $report = [ordered]@{
        Label          = $Label
        Size           = $Bytes.Length
        HasBom         = $false
        BomType        = "None"
        Crlf           = 0
        Lf             = 0
        BareCr         = 0
        EolConvention  = ""
        HighBytes      = 0
        FffdCount      = 0
        # Win1252 single-byte diacritics (E0-FF range, excluding C3 which
        # is ambiguous -- it's both Win1252 A-tilde and UTF-8 lead byte)
        Win1252Accents = @{}
        # UTF-8 two-byte sequences (C2/C3 + continuation)
        Utf8Sequences  = @{}
        # Raw histogram of all bytes > 0x7F
        HighByteHist   = @{}
        # Determined convention
        Convention     = ""
        # Detailed diacritical positions (for -ShowContext)
        DiacriticPositions = @()
    }

    # BOM detection
    if ($Bytes.Length -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) {
        $report.HasBom = $true
        $report.BomType = "UTF-8"
    }
    elseif ($Bytes.Length -ge 2 -and $Bytes[0] -eq 0xFF -and $Bytes[1] -eq 0xFE) {
        $report.HasBom = $true
        $report.BomType = "UTF-16 LE"
    }
    elseif ($Bytes.Length -ge 2 -and $Bytes[0] -eq 0xFE -and $Bytes[1] -eq 0xFF) {
        $report.HasBom = $true
        $report.BomType = "UTF-16 BE"
    }

    # Line endings and high-byte scan
    for ($i = 0; $i -lt $Bytes.Length; $i++) {
        $b = $Bytes[$i]

        # Line endings
        if ($b -eq 0x0D) {
            if ($i + 1 -lt $Bytes.Length -and $Bytes[$i + 1] -eq 0x0A) {
                $report.Crlf++
                $i++  # skip the LF
            }
            else {
                $report.BareCr++
            }
        }
        elseif ($b -eq 0x0A) {
            $report.Lf++
        }

        # High bytes
        if ($b -gt 0x7F) {
            $report.HighBytes++
            $report.HighByteHist[$b] = $(if($report.HighByteHist[$b]){$report.HighByteHist[$b]}else{0}) + 1

            # U+FFFD detection (EF BF BD)
            if ($b -eq 0xEF -and $i + 2 -lt $Bytes.Length -and
                $Bytes[$i + 1] -eq 0xBF -and $Bytes[$i + 2] -eq 0xBD) {
                $report.FffdCount++
            }

            # UTF-8 two-byte sequence detection (C2-C3 lead + 80-BF cont)
            if (($b -eq 0xC2 -or $b -eq 0xC3) -and
                $i + 1 -lt $Bytes.Length -and
                $Bytes[$i + 1] -ge 0x80 -and $Bytes[$i + 1] -le 0xBF) {

                $pair = "{0:X2}{1:X2}" -f $b, $Bytes[$i + 1]
                $report.Utf8Sequences[$pair] = $(if($report.Utf8Sequences[$pair]){$report.Utf8Sequences[$pair]}else{0}) + 1
                $report.DiacriticPositions += [PSCustomObject]@{
                    Position = $i
                    Type     = "UTF-8"
                    Hex      = $pair
                    Name     = if ($Utf8DiacriticMap[$pair]) { $Utf8DiacriticMap[$pair] } else { "U+{0:X4}" -f ((($b -band 0x1F) -shl 6) -bor ($Bytes[$i+1] -band 0x3F)) }
                }
            }
            # Win1252 single-byte diacritic detection (E0-FF range)
            # Exclude bytes that are part of a detected UTF-8 sequence
            elseif ($b -ge 0xE0 -and $b -le 0xFF) {
                # Check this isn't the continuation byte of a C2/C3 lead
                $prevIsLead = ($i -gt 0 -and ($Bytes[$i - 1] -eq 0xC2 -or $Bytes[$i - 1] -eq 0xC3))
                if (-not $prevIsLead) {
                    $report.Win1252Accents[$b] = $(if($report.Win1252Accents[$b]){$report.Win1252Accents[$b]}else{0}) + 1
                    $report.DiacriticPositions += [PSCustomObject]@{
                        Position = $i
                        Type     = "Win1252"
                        Hex      = "{0:X2}" -f $b
                        Name     = if ($Win1252Map[$b]) { $Win1252Map[$b] } else { "Win1252 0x{0:X2}" -f $b }
                    }
                }
            }
            # Other high bytes in C0-DF range (potential Win1252 uppercase
            # accented or UTF-8 lead bytes not followed by valid continuation)
            elseif ($b -ge 0xC0 -and $b -le 0xDF -and $b -ne 0xC2 -and $b -ne 0xC3) {
                # C0-C1 are overlong UTF-8 (invalid), C4-DF are 2-byte leads
                # for characters above U+00FF -- check if followed by continuation
                if ($i + 1 -lt $Bytes.Length -and $Bytes[$i + 1] -ge 0x80 -and $Bytes[$i + 1] -le 0xBF) {
                    $pair = "{0:X2}{1:X2}" -f $b, $Bytes[$i + 1]
                    $cp = (($b -band 0x1F) -shl 6) -bor ($Bytes[$i+1] -band 0x3F)
                    $report.Utf8Sequences[$pair] = $(if($report.Utf8Sequences[$pair]){$report.Utf8Sequences[$pair]}else{0}) + 1
                    $report.DiacriticPositions += [PSCustomObject]@{
                        Position = $i
                        Type     = "UTF-8"
                        Hex      = $pair
                        Name     = "U+{0:X4}" -f $cp
                    }
                }
                else {
                    # Standalone high byte -- Win1252 interpretation
                    $report.Win1252Accents[$b] = $(if($report.Win1252Accents[$b]){$report.Win1252Accents[$b]}else{0}) + 1
                    $report.DiacriticPositions += [PSCustomObject]@{
                        Position = $i
                        Type     = "Win1252"
                        Hex      = "{0:X2}" -f $b
                        Name     = if ($Win1252Map[$b]) { $Win1252Map[$b] } else { "Win1252 0x{0:X2}" -f $b }
                    }
                }
            }
            # 80-BF range standalone (not after a C2/C3 lead)
            elseif ($b -ge 0x80 -and $b -le 0xBF) {
                $prevIsLead = ($i -gt 0 -and $Bytes[$i - 1] -ge 0xC0 -and $Bytes[$i - 1] -le 0xDF)
                if (-not $prevIsLead) {
                    $report.Win1252Accents[$b] = $(if($report.Win1252Accents[$b]){$report.Win1252Accents[$b]}else{0}) + 1
                    $report.DiacriticPositions += [PSCustomObject]@{
                        Position = $i
                        Type     = "Win1252"
                        Hex      = "{0:X2}" -f $b
                        Name     = if ($Win1252Map[$b]) { $Win1252Map[$b] } else { "Win1252 0x{0:X2}" -f $b }
                    }
                }
            }
        }
    }

    # Line-ending convention
    $report.EolConvention = if ($report.Crlf -gt 0 -and $report.Lf -eq 0) { "CRLF" }
        elseif ($report.Lf -gt 0 -and $report.Crlf -eq 0) { "LF" }
        elseif ($report.Crlf -gt 0 -and $report.Lf -gt 0) { "MIXED (CRLF=$($report.Crlf) LF=$($report.Lf))" }
        elseif ($report.BareCr -gt 0) { "CR (old Mac)" }
        else { "NONE (single line?)" }
    if ($report.BareCr -gt 0 -and $report.EolConvention -ne "CR (old Mac)") {
        $report.EolConvention += " + $($report.BareCr) bare CR"
    }

    # Encoding convention determination
    $hasWin1252 = $report.Win1252Accents.Count -gt 0
    $hasUtf8    = $report.Utf8Sequences.Count -gt 0

    $report.Convention = if ($hasWin1252 -and $hasUtf8) { "MIXED (Win1252 + UTF-8)" }
        elseif ($hasWin1252) { "Win1252" }
        elseif ($hasUtf8)    { "UTF-8 (no BOM)" }
        elseif ($report.HasBom -and $report.BomType -eq "UTF-8") { "UTF-8 (with BOM)" }
        elseif ($report.HighBytes -eq 0) { "ASCII-only" }
        else { "Unknown (high bytes but no clear pattern)" }

    return [PSCustomObject]$report
}

function Write-EncodingReport {
    <# Formats and prints a Measure-FileEncoding result. #>
    param(
        [PSCustomObject]$Report,
        [byte[]]$Bytes,
        [switch]$ShowContext
    )

    $sep = "-" * 70
    Write-Host "`n$sep" -ForegroundColor DarkCyan
    Write-Host "  $($Report.Label)" -ForegroundColor Cyan
    Write-Host "$sep" -ForegroundColor DarkCyan

    # Basic info
    Write-Host "  Size:           $($Report.Size) bytes"
    Write-Host "  BOM:            $(if($Report.HasBom){"YES ($($Report.BomType))"}else{"None"})"
    Write-Host "  Line endings:   $($Report.EolConvention)"
    Write-Host "  High bytes:     $($Report.HighBytes)"
    Write-Host "  U+FFFD:         $($Report.FffdCount)" -ForegroundColor $(if($Report.FffdCount -gt 0){"Red"}else{"Green"})

    # Convention
    $convColor = switch -Wildcard ($Report.Convention) {
        "MIXED*"  { "Red" }
        "Win1252" { "Yellow" }
        "UTF-8*"  { "Cyan" }
        "ASCII*"  { "Green" }
        default   { "Gray" }
    }
    Write-Host "  Convention:     $($Report.Convention)" -ForegroundColor $convColor

    # Diacritical inventory
    if ($Report.Win1252Accents.Count -gt 0) {
        Write-Host "`n  Win1252 single-byte diacritics:" -ForegroundColor Yellow
        foreach ($entry in ($Report.Win1252Accents.GetEnumerator() | Sort-Object Name)) {
            $name = if ($Win1252Map[[int]$entry.Key]) { $Win1252Map[[int]$entry.Key] } else { "0x{0:X2}" -f $entry.Key }
            Write-Host ("    0x{0:X2}  {1,-25} x{2}" -f $entry.Key, $name, $entry.Value)
        }
    }

    if ($Report.Utf8Sequences.Count -gt 0) {
        Write-Host "`n  UTF-8 multi-byte sequences:" -ForegroundColor Cyan
        foreach ($entry in ($Report.Utf8Sequences.GetEnumerator() | Sort-Object Name)) {
            $name = if ($Utf8DiacriticMap[$entry.Key]) { $Utf8DiacriticMap[$entry.Key] } else { $entry.Key }
            Write-Host ("    $($entry.Key)  {0,-25} x{1}" -f $name, $entry.Value)
        }
    }

    # Show context for each diacritical position
    if ($ShowContext -and $Bytes -and $Report.DiacriticPositions.Count -gt 0) {
        Write-Host "`n  Diacritical positions (first 30):" -ForegroundColor DarkGray
        $shown = 0
        foreach ($pos in $Report.DiacriticPositions) {
            if ($shown -ge 30) {
                Write-Host "    ... ($($Report.DiacriticPositions.Count - 30) more)" -ForegroundColor DarkGray
                break
            }
            $lineNum = Get-LineNumber -Bytes $Bytes -Position $pos.Position
            $ctx = Get-ByteContext -Bytes $Bytes -Position $pos.Position
            Write-Host ("    L{0,-5} {1,-7} {2,-6} {3,-25} |{4}" -f $lineNum, $pos.Type, $pos.Hex, $pos.Name, $ctx)
            $shown++
        }
    }

    # High-byte histogram (compact)
    if ($Report.HighByteHist.Count -gt 0) {
        Write-Host "`n  High-byte histogram:" -ForegroundColor DarkGray
        $histLine = ($Report.HighByteHist.GetEnumerator() | Sort-Object Name |
            ForEach-Object { "0x{0:X2}={1}" -f $_.Key, $_.Value }) -join "  "
        Write-Host "    $histLine"
    }
}

function Compare-WithSvnBase {
    <# Compares working copy against SVN BASE revision. #>
    param(
        [string]$FilePath,
        [PSCustomObject]$WorkingReport,
        [byte[]]$WorkingBytes
    )

    # Export SVN base to temp
    $tempBase = [IO.Path]::GetTempFileName()
    try {
        $svnOutput = & svn export -r BASE $FilePath $tempBase --force 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Host "`n  SVN comparison: SKIPPED (not versioned or svn error)" -ForegroundColor DarkGray
            return
        }

        $baseBytes = [IO.File]::ReadAllBytes($tempBase)
        $baseReport = Measure-FileEncoding -Bytes $baseBytes -Label "SVN BASE"

        Write-Host "`n  === SVN BASE comparison ===" -ForegroundColor Magenta

        # Convention comparison
        if ($baseReport.Convention -ne $WorkingReport.Convention) {
            Write-Host "  ! CONVENTION CHANGED: $($baseReport.Convention) -> $($WorkingReport.Convention)" -ForegroundColor Red
        }
        else {
            Write-Host "  OK Convention unchanged: $($WorkingReport.Convention)" -ForegroundColor Green
        }

        # Line-ending comparison
        if ($baseReport.EolConvention -ne $WorkingReport.EolConvention) {
            Write-Host "  ! LINE ENDINGS CHANGED: $($baseReport.EolConvention) -> $($WorkingReport.EolConvention)" -ForegroundColor Red
        }
        else {
            Write-Host "  OK Line endings unchanged: $($WorkingReport.EolConvention)" -ForegroundColor Green
        }

        # BOM comparison
        if ($baseReport.HasBom -ne $WorkingReport.HasBom -or $baseReport.BomType -ne $WorkingReport.BomType) {
            Write-Host "  ! BOM CHANGED: $($baseReport.BomType) -> $($WorkingReport.BomType)" -ForegroundColor Red
        }

        # U+FFFD comparison
        if ($WorkingReport.FffdCount -gt $baseReport.FffdCount) {
            Write-Host "  ! NEW U+FFFD REPLACEMENTS: $($baseReport.FffdCount) -> $($WorkingReport.FffdCount)" -ForegroundColor Red
        }

        # High-byte histogram delta
        $allKeys = @($baseReport.HighByteHist.Keys) + @($WorkingReport.HighByteHist.Keys) | Sort-Object -Unique
        $deltas = @()
        foreach ($key in $allKeys) {
            $baseCount = if ($baseReport.HighByteHist.ContainsKey($key)) { $baseReport.HighByteHist[$key] } else { 0 }
            $workCount = if ($WorkingReport.HighByteHist.ContainsKey($key)) { $WorkingReport.HighByteHist[$key] } else { 0 }
            $diff = $workCount - $baseCount
            if ($diff -ne 0) {
                $name = if ($Win1252Map[[int]$key]) { $Win1252Map[[int]$key] }
                        else { "0x{0:X2}" -f $key }
                $deltas += [PSCustomObject]@{
                    Byte = "0x{0:X2}" -f $key
                    Name = $name
                    Base = $baseCount
                    Work = $workCount
                    Delta = if ($diff -gt 0) { "+$diff" } else { "$diff" }
                }
            }
        }

        if ($deltas.Count -gt 0) {
            Write-Host "`n  High-byte deltas (base -> working):" -ForegroundColor Yellow
            foreach ($d in $deltas) {
                $color = if ($d.Delta -match '^\+') { "Green" } else { "Red" }
                Write-Host ("    {0}  {1,-30} {2,4} -> {3,-4}  ({4})" -f $d.Byte, $d.Name, $d.Base, $d.Work, $d.Delta) -ForegroundColor $color
            }
        }
        else {
            Write-Host "  OK High-byte histogram unchanged" -ForegroundColor Green
        }

        # Diacritical-type delta (Win1252 vs UTF-8 counts)
        $baseW = ($baseReport.Win1252Accents.Values | Measure-Object -Sum).Sum
        $baseU = ($baseReport.Utf8Sequences.Values | Measure-Object -Sum).Sum
        $workW = ($WorkingReport.Win1252Accents.Values | Measure-Object -Sum).Sum
        $workU = ($WorkingReport.Utf8Sequences.Values | Measure-Object -Sum).Sum

        if ($baseW -ne $workW -or $baseU -ne $workU) {
            Write-Host "`n  Diacritical encoding counts:" -ForegroundColor Yellow
            Write-Host "    Win1252 single-byte: $baseW -> $workW  ($(if($workW-$baseW -ge 0){'+'}else{''})$($workW-$baseW))"
            Write-Host "    UTF-8 multi-byte:    $baseU -> $workU  ($(if($workU-$baseU -ge 0){'+'}else{''})$($workU-$baseU))"

            if ($baseW -eq 0 -and $workW -gt 0) {
                Write-Host "    ! BASE had ZERO Win1252 accents -- new ones are INCONSISTENT!" -ForegroundColor Red
            }
            if ($baseU -eq 0 -and $workU -gt 0) {
                Write-Host "    ! BASE had ZERO UTF-8 sequences -- new ones are INCONSISTENT!" -ForegroundColor Red
            }
        }

        # Byte-level diff zones
        $sizeDiff = $baseBytes.Length - $WorkingBytes.Length
        Write-Host "`n  Byte-level diff:" -ForegroundColor DarkGray
        Write-Host "    Size: $($baseBytes.Length) -> $($WorkingBytes.Length)  ($(if($sizeDiff -gt 0){'-'}else{'+' })$([Math]::Abs($sizeDiff)) bytes)"

        # Find first and last diff
        $firstDiff = -1
        $minLen = [Math]::Min($baseBytes.Length, $WorkingBytes.Length)
        for ($i = 0; $i -lt $minLen; $i++) {
            if ($baseBytes[$i] -ne $WorkingBytes[$i]) {
                $firstDiff = $i
                break
            }
        }

        if ($firstDiff -eq -1 -and $baseBytes.Length -eq $WorkingBytes.Length) {
            Write-Host "    Files are IDENTICAL" -ForegroundColor Green
        }
        elseif ($firstDiff -ge 0) {
            $firstDiffLine = Get-LineNumber -Bytes $WorkingBytes -Position $firstDiff
            Write-Host "    Pre-edit:  bytes 0..$($firstDiff-1) IDENTICAL" -ForegroundColor Green
            Write-Host "    First diff at byte $firstDiff (line ~$firstDiffLine)"

            # Find re-alignment after edit
            if ($sizeDiff -ne 0) {
                $found = $false
                for ($startCur = $firstDiff + 10; $startCur -lt $WorkingBytes.Length - 100; $startCur++) {
                    $match = $true
                    for ($j = 0; $j -lt 50; $j++) {
                        $baseI = $startCur + $sizeDiff
                        if ($baseI + $j -ge $baseBytes.Length -or $startCur + $j -ge $WorkingBytes.Length) { $match = $false; break }
                        if ($WorkingBytes[$startCur + $j] -ne $baseBytes[$baseI + $j]) { $match = $false; break }
                    }
                    if ($match) {
                        # Verify rest of file
                        $restOk = $true
                        for ($k = $startCur; $k -lt $WorkingBytes.Length; $k++) {
                            if ($k + $sizeDiff -ge $baseBytes.Length) { break }
                            if ($WorkingBytes[$k] -ne $baseBytes[$k + $sizeDiff]) { $restOk = $false; break }
                        }
                        if ($restOk) {
                            $endLine = Get-LineNumber -Bytes $WorkingBytes -Position $startCur
                            Write-Host "    Edit zone: bytes $firstDiff..$($startCur-1) (lines ~$firstDiffLine..~$endLine)"
                            Write-Host "    Post-edit: bytes $startCur..end IDENTICAL" -ForegroundColor Green
                            $found = $true
                            break
                        }
                    }
                }
                if (-not $found) {
                    Write-Host "    ! Could not find clean re-alignment after edit" -ForegroundColor Yellow
                }
            }
        }
    }
    finally {
        Remove-Item $tempBase -Force -ErrorAction SilentlyContinue
    }
}

# -- Main entry ----------------------------------------------------

foreach ($filePath in $Path) {
    $resolved = Resolve-Path $filePath -ErrorAction SilentlyContinue
    if (-not $resolved) {
        Write-Host "  x File not found: $filePath" -ForegroundColor Red
        continue
    }
    foreach ($rp in $resolved) {
        $fullPath = $rp.Path
        $bytes = [IO.File]::ReadAllBytes($fullPath)
        $report = Measure-FileEncoding -Bytes $bytes -Label $fullPath

        Write-EncodingReport -Report $report -Bytes $bytes -ShowContext:$ShowContext

        if ($CompareSvn) {
            Compare-WithSvnBase -FilePath $fullPath -WorkingReport $report -WorkingBytes $bytes
        }

        Write-Host ""
    }
}
