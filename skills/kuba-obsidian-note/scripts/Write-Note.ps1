<#
.SYNOPSIS
    Creates or updates an AI ticket note: UTF-8 without BOM, LF only,
    timestamps taken from the clock.

.DESCRIPTION
    Format: guidelines/common/notes.md. A note has an Overview (a **Now** line,
    then a milestone table, oldest first) and a Journal (entries newest first).

    In one call, in this order:
    - creates the note from templates/notes/ticket-note.md if it does not exist
      (-Key, -Type, -Parent fill the header), or rewrites it with -Content;
    - replaces the **Now** line (-Now);
    - appends a milestone row to the Overview table (-Step, -Outcome);
    - inserts a Journal entry on top (-EntryTitle, -EntryBody);
    - normalizes the whole file to UTF-8 without BOM and LF, then reports
      the LF, CRLF and BOM counts.

    -NormalizeOnly alone only re-saves the file (after an `edit` tool change).

.PARAMETER Path
    Full path of the note, e.g. <Notes folder>\KUBA-12345-IA - Short title.md.

.PARAMETER Key
    Jira key for the header of a new note. Without it the header says
    "No Jira ticket".

.PARAMETER Type
    Card type for the header of a new note (Bug, US, TS, Analysis, Dev subtask).

.PARAMETER Parent
    File name (without .md) of the chantier parent note, linked in the header.

.PARAMETER Content
    Full content for a complete rewrite. Avoid it for updates.

.PARAMETER Now
    One line: where the task stands and what comes next.

.PARAMETER Step
    Milestone name for the Overview row (needs -Outcome).

.PARAMETER Outcome
    Milestone outcome for the Overview row. A '|' is escaped.

.PARAMETER EntryTitle
    "<step>: <summary>". The script adds "### yyyy-MM-dd HH:mm - " in front.

.PARAMETER EntryBody
    Markdown body of the entry; pass it as a single-quoted here-string.

.PARAMETER NormalizeOnly
    Only normalize the existing file.

.EXAMPLE
    & "<skill folder>\scripts\Write-Note.ps1" -Path "<Notes folder>\KUBA-12345-IA - Short title.md" -Key KUBA-12345 -Type Bug -Now "Card read; analysis next" -Step "Card read" -Outcome "Bug, ready to analyse" -EntryTitle "Card read: scope and gaps" -EntryBody @'
    #### Card
    - ...
    '@

.EXAMPLE
    & "<skill folder>\scripts\Write-Note.ps1" -Path "<note>" -NormalizeOnly
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Path,
    [string]$Key,
    [string]$Type,
    [string]$Parent,
    [string]$Content,
    [string]$Now,
    [string]$Step,
    [string]$Outcome,
    [string]$EntryTitle,
    [string]$EntryBody,
    [switch]$NormalizeOnly
)

$ErrorActionPreference = 'Stop'
$enc = [Text.UTF8Encoding]::new($false)
$dash = [string][char]0x2014
$dot = [string][char]0x00B7
$jiraBase = 'https://transport-solutions.atlassian.net/browse/'
$template = Join-Path $PSScriptRoot '..\..\..\templates\notes\ticket-note.md'

function ConvertTo-Lf([string]$Text) { $Text.Replace("`r`n", "`n").Replace("`r", "`n") }

if ($Step -and -not $Outcome) { throw '-Step needs -Outcome.' }
if ($Outcome -and -not $Step) { throw '-Outcome needs -Step.' }
if ($EntryBody -and -not $EntryTitle) { throw '-EntryBody needs -EntryTitle.' }
$hasContent = $PSBoundParameters.ContainsKey('Content')
if ($NormalizeOnly -and ($hasContent -or $Now -or $Step -or $EntryTitle)) { throw '-NormalizeOnly cannot be combined with changes.' }

$exists = Test-Path -LiteralPath $Path -PathType Leaf
if ($hasContent) {
    $text = $Content
}
elseif ($exists) {
    $text = $enc.GetString([IO.File]::ReadAllBytes($Path))
    if ($text.Length -gt 0 -and $text[0] -eq [char]0xFEFF) { $text = $text.Substring(1) }
}
elseif ($NormalizeOnly) {
    throw "File not found: $Path"
}
else {
    if (-not (Test-Path -LiteralPath $template)) { throw "Template not found: $template" }
    $header = if ($Key) { "[$Key]($jiraBase$Key)" } else { 'No Jira ticket' }
    if ($Type) { $header += " $dot $Type" }
    if ($Parent) { $header += " $dot Parent: [[$Parent]]" }
    $text = $enc.GetString([IO.File]::ReadAllBytes($template))
    $text = $text.Replace('{{HEADER}}', $header).Replace('{{NOW}}', 'Note created.')
}

$lines = [Collections.Generic.List[string]]::new([string[]](ConvertTo-Lf $text).Split("`n"))

function Get-LineIndex([string]$Pattern) {
    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match $Pattern) { return $i } }
    return -1
}

function Get-JournalIndex {
    $j = Get-LineIndex '^## Journal\s*$'
    if ($j -lt 0) { throw 'No "## Journal" heading: add the Overview and Journal sections first (see guidelines/common/notes.md).' }
    return $j
}

if ($Now) {
    $i = Get-LineIndex '^\*\*Now\*\*:'
    if ($i -lt 0) { throw 'No "**Now**:" line: add the Overview section first (see guidelines/common/notes.md).' }
    $lines[$i] = "**Now**: $(($Now.Trim() -replace '\s*\r?\n\s*', ' '))"
}

if ($Step) {
    $k = (Get-JournalIndex) - 1
    while ($k -ge 0 -and $lines[$k].Trim() -eq '') { $k-- }
    $cell = { param($s) ($s.Trim() -replace '\s*\r?\n\s*', ' ').Replace('|', '\|') }
    $lines.Insert($k + 1, "| $(Get-Date -Format 'yyyy-MM-dd') | $(& $cell $Step) | $(& $cell $Outcome) |")
}

if ($EntryTitle) {
    $next = (Get-JournalIndex) + 1
    $entry = [Collections.Generic.List[string]]::new()
    $entry.Add('')
    $entry.Add("### $(Get-Date -Format 'yyyy-MM-dd HH:mm') $dash $(($EntryTitle.Trim() -replace '\s*\r?\n\s*', ' '))")
    if ($EntryBody) {
        $entry.Add('')
        foreach ($l in (ConvertTo-Lf $EntryBody.Trim("`r", "`n")).Split("`n")) { $entry.Add($l.TrimEnd()) }
    }
    while ($next -lt $lines.Count -and $lines[$next].Trim() -eq '') { $lines.RemoveAt($next) }
    if ($next -lt $lines.Count) { $entry.Add('') }
    $lines.InsertRange($next, $entry)
}

$dir = Split-Path -Parent $Path
if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
$out = ($lines -join "`n").TrimEnd("`n") + "`n"
[IO.File]::WriteAllBytes($Path, $enc.GetBytes($out))

$bytes = [IO.File]::ReadAllBytes($Path)
$lf = 0; $crlf = 0
for ($i = 0; $i -lt $bytes.Length; $i++) {
    if ($bytes[$i] -eq 0x0A) { if ($i -gt 0 -and $bytes[$i - 1] -eq 0x0D) { $crlf++ } else { $lf++ } }
}
$bom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
$action = if (-not $exists) { 'Created' } elseif ($NormalizeOnly) { 'Normalized' } else { 'Updated' }
Write-Host "$action $Path"
Write-Host "  LF=$lf CRLF=$crlf BOM=$bom"
if ($crlf -gt 0 -or $bom) { Write-Warning 'Encoding convention NOT respected (expected LF only, no BOM).' }
