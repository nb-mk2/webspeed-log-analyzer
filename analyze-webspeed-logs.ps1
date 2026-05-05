<#
.SYNOPSIS
Analyzes WebSpeed execution logs and produces runtime statistics by file or procedure.

.DESCRIPTION
Reads one or more text log files, searches for lines that match the pattern
"Fin: Name 15 <--->", extracts the file/procedure name and duration in seconds,
groups the results by name, and calculates execution count, average, minimum,
maximum, and total runtime.

The script can optionally normalize ".htm" and ".html" entries into the same
grouping key. Results are shown in the console and can also be exported to CSV.

.PARAMETER Path
One or more input files or directories. When a directory is provided, the
script searches for files that match -Filter.

.PARAMETER Filter
File filter used when -Path points to a directory. Defaults to "*.txt".

.PARAMETER Recurse
Searches directories recursively when present.

.PARAMETER MergeHtmlExtensions
Groups ".htm" and ".html" entries under the same name by removing the extension
after converting the value to lowercase.

.PARAMETER OutputCsv
Optional path for the CSV export file.

.PARAMETER Encoding
Text encoding used to read input files. Use "Auto" to detect common BOM-based
encodings and fall back to the system default when needed.

.EXAMPLE
.\analyze-webspeed-logs.ps1 -Path .\logs -Filter *.txt

Analyzes all matching log files in the .\logs directory and displays the
summary table in the console.

.EXAMPLE
.\analyze-webspeed-logs.ps1 -Path .\logs, .\archive\run-01.txt -Filter *.log -Recurse -MergeHtmlExtensions -OutputCsv .\output\summary.csv

Analyzes multiple inputs, searches directories recursively, merges .htm/.html
entries, and exports the summary to CSV.

.NOTES
Spanish parameter aliases are included for convenience:
-Path => -Ruta
-Filter => -Filtro
-Recurse => -Recursivo
-MergeHtmlExtensions => -UnificarHtmHtml
-OutputCsv => -SalidaCsv
-Encoding => -Codificacion
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [Alias("Ruta")]
    [string[]]$Path = @("."),

    [Alias("Filtro")]
    [string]$Filter = "*.txt",

    [Alias("Recursivo")]
    [switch]$Recurse,

    [Alias("UnificarHtmHtml")]
    [switch]$MergeHtmlExtensions,

    [Alias("SalidaCsv")]
    [string]$OutputCsv,

    [Alias("Codificacion")]
    [ValidateSet("Auto", "Ascii", "BigEndianUnicode", "Default", "Oem", "Unicode", "Utf8", "Utf32")]
    [string]$Encoding = "Auto"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$pattern = "Fin:\s*(?<Name>\S+)\s+(?<Seconds>\d+)\s+<[-]+>"

function Get-TextEncoding {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name
    )

    switch ($Name) {
        "Ascii"              { return [System.Text.Encoding]::ASCII }
        "BigEndianUnicode"   { return [System.Text.Encoding]::BigEndianUnicode }
        "Default"            { return [System.Text.Encoding]::Default }
        "Oem"                { return [System.Text.Encoding]::GetEncoding([System.Console]::OutputEncoding.CodePage) }
        "Unicode"            { return [System.Text.Encoding]::Unicode }
        "Utf8"               { return [System.Text.UTF8Encoding]::new($false, $false) }
        "Utf32"              { return [System.Text.Encoding]::UTF32 }
        default              { throw "Unsupported encoding: $Name" }
    }
}

function Read-LogText {
    param(
        [Parameter(Mandatory = $true)]
        [string]$LiteralPath,

        [Parameter(Mandatory = $true)]
        [string]$SelectedEncoding
    )

    $bytes = [System.IO.File]::ReadAllBytes($LiteralPath)
    if ($bytes.Length -eq 0) {
        return ""
    }

    if ($SelectedEncoding -ne "Auto") {
        $encoding = Get-TextEncoding -Name $SelectedEncoding
        return $encoding.GetString($bytes)
    }

    # Detect common BOMs first; otherwise try UTF-8 and fall back to the
    # current system default so the script remains practical on Windows logs.
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        return [System.Text.Encoding]::UTF8.GetString($bytes, 3, $bytes.Length - 3)
    }

    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
        return [System.Text.Encoding]::Unicode.GetString($bytes, 2, $bytes.Length - 2)
    }

    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF) {
        return [System.Text.Encoding]::BigEndianUnicode.GetString($bytes, 2, $bytes.Length - 2)
    }

    if ($bytes.Length -ge 4 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE -and $bytes[2] -eq 0x00 -and $bytes[3] -eq 0x00) {
        return [System.Text.Encoding]::UTF32.GetString($bytes, 4, $bytes.Length - 4)
    }

    try {
        $strictUtf8 = [System.Text.UTF8Encoding]::new($false, $true)
        return $strictUtf8.GetString($bytes)
    }
    catch {
        return [System.Text.Encoding]::Default.GetString($bytes)
    }
}

function Resolve-InputFiles {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$InputPath,

        [Parameter(Mandatory = $true)]
        [string]$InputFilter,

        [Parameter(Mandatory = $true)]
        [bool]$SearchRecursively
    )

    $resolvedFiles = New-Object System.Collections.Generic.List[System.IO.FileInfo]

    foreach ($item in $InputPath) {
        if (-not (Test-Path -LiteralPath $item)) {
            throw "Path not found: $item"
        }

        $target = Get-Item -LiteralPath $item

        if ($target.PSIsContainer) {
            $childParams = @{
                LiteralPath = $target.FullName
                File        = $true
                Filter      = $InputFilter
            }

            if ($SearchRecursively) {
                $childParams["Recurse"] = $true
            }

            foreach ($file in Get-ChildItem @childParams) {
                $resolvedFiles.Add($file)
            }
        }
        else {
            $resolvedFiles.Add($target)
        }
    }

    return $resolvedFiles | Sort-Object FullName -Unique
}

function Get-GroupingName {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [bool]$NormalizeHtml
    )

    if (-not $NormalizeHtml) {
        return $Name
    }

    return ($Name.ToLowerInvariant() -replace "\.html?$", "")
}

$inputFiles = Resolve-InputFiles -InputPath $Path -InputFilter $Filter -SearchRecursively $Recurse.IsPresent

if (-not $inputFiles) {
    throw "No files were found for the provided path and filter."
}

$entries = foreach ($file in $inputFiles) {
    $content = Read-LogText -LiteralPath $file.FullName -SelectedEncoding $Encoding

    foreach ($match in [System.Text.RegularExpressions.Regex]::Matches($content, $pattern)) {
        $originalName = $match.Groups["Name"].Value
        $seconds = [int]$match.Groups["Seconds"].Value

        [PSCustomObject]@{
            OriginalName = $originalName
            GroupName    = Get-GroupingName -Name $originalName -NormalizeHtml $MergeHtmlExtensions.IsPresent
            Seconds      = $seconds
            SourceLog    = $file.Name
        }
    }
}

if (-not $entries) {
    throw "No matching execution lines were found in the provided files."
}

$summary = $entries |
    Group-Object -Property GroupName |
    ForEach-Object {
        $groupEntries = $_.Group
        $stats = $groupEntries | Measure-Object -Property Seconds -Average -Minimum -Maximum -Sum

        [PSCustomObject]@{
            Name            = $_.Name
            ExecutionCount  = $groupEntries.Count
            AverageSeconds  = [Math]::Round([double]$stats.Average, 2)
            MinimumSeconds  = [int]$stats.Minimum
            MaximumSeconds  = [int]$stats.Maximum
            TotalSeconds    = [int]$stats.Sum
        }
    } |
    Sort-Object -Property TotalSeconds, ExecutionCount, AverageSeconds -Descending

$summary | Format-Table -AutoSize

if ($OutputCsv) {
    $parentDirectory = Split-Path -Path $OutputCsv -Parent
    if ($parentDirectory -and -not (Test-Path -LiteralPath $parentDirectory)) {
        $null = New-Item -ItemType Directory -Path $parentDirectory -Force
    }

    $summary | Export-Csv -Path $OutputCsv -NoTypeInformation -Encoding UTF8
    Write-Host ""
    Write-Host "CSV exported to: $OutputCsv"
}
