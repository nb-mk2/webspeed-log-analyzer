# webspeed-log-analyzer

[Spanish version / Versión en español](README.es.md)

PowerShell utility for parsing WebSpeed execution logs and producing runtime statistics by file or procedure.

`webspeed-log-analyzer` reads one or more text log files, extracts entries that look like `Fin: Name 15 <--->`, groups them by file or procedure name, and calculates execution count, average duration, minimum, maximum, and total accumulated time.

## Short project description

Analyze WebSpeed execution logs and generate per-file runtime statistics in the console or CSV.

## Features

- Reads one or many text log files.
- Supports directories and individual files as input.
- Extracts execution name and duration from `Fin:` log lines.
- Groups results by file or procedure name.
- Calculates execution count, average, minimum, maximum, and total seconds.
- Optionally merges `.htm` and `.html` into the same grouped key.
- Displays a summary table in the console.
- Exports results to CSV.

## Repository structure

```text
webspeed-log-analyzer/
├─ analyze-webspeed-logs.ps1
├─ README.md
├─ LICENSE
├─ .gitignore
└─ examples/
   ├─ sample-log.txt
   └─ sample-output.csv
```

## Requirements

- PowerShell 5.1 or newer
- Text log files containing lines with this pattern:

```text
Fin: SomeFile.htm 15 <---> 
```

## Parameters

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `-Path` | `string[]` | `.` | One or more input files or directories. |
| `-Filter` | `string` | `*.txt` | File filter used when a path points to a directory. |
| `-Recurse` | `switch` | `False` | Searches directories recursively. |
| `-MergeHtmlExtensions` | `switch` | `False` | Treats `.htm` and `.html` as the same grouped name. |
| `-OutputCsv` | `string` | empty | Exports the summary to a CSV file. |
| `-Encoding` | `string` | `Auto` | Input file encoding. Supported values: `Auto`, `Ascii`, `BigEndianUnicode`, `Default`, `Oem`, `Unicode`, `Utf8`, `Utf32`. |

The script also includes Spanish aliases for convenience:

- `-Ruta` for `-Path`
- `-Filtro` for `-Filter`
- `-Recursivo` for `-Recurse`
- `-UnificarHtmHtml` for `-MergeHtmlExtensions`
- `-SalidaCsv` for `-OutputCsv`
- `-Codificacion` for `-Encoding`

## Usage

Analyze all `.txt` files in the current directory:

```powershell
.\analyze-webspeed-logs.ps1
```

If Windows blocks local script execution, run it like this:

```powershell
powershell -ExecutionPolicy Bypass -File .\analyze-webspeed-logs.ps1
```

Analyze a specific directory:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\logs
```

Analyze recursively and export to CSV:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\logs -Filter *.log -Recurse -OutputCsv .\output\summary.csv
```

Merge `.htm` and `.html` before grouping:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\logs -MergeHtmlExtensions
```

Analyze mixed inputs: directories and individual files:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\logs, .\archive\run-01.txt -Filter *.txt
```

Use the Spanish-compatible parameter names:

```powershell
.\analyze-webspeed-logs.ps1 -Ruta .\logs -Filtro *.txt -UnificarHtmHtml -SalidaCsv .\salida\resumen.csv
```

## Example input

File: [examples/sample-log.txt](examples/sample-log.txt)

```text
2026-04-21 09:10:01 Starting request processing
Fin: invoice.htm 15 <---> 
Fin: invoice.html 18 <---> 
2026-04-21 09:10:20 Waiting for next request
Fin: login.p 7 <---> 
Fin: invoice.htm 12 <---> 
Fin: login.p 9 <---> 
Fin: report.w 30 <---> 
```

## Example console output

Command:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\examples\sample-log.txt -MergeHtmlExtensions
```

Output:

```text
Name    ExecutionCount AverageSeconds MinimumSeconds MaximumSeconds TotalSeconds
----    -------------- -------------- -------------- -------------- ------------
invoice               3             15             12             18           45
report.w              1             30             30             30           30
login.p               2              8              7              9           16
```

## Example CSV output

Command:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\examples\sample-log.txt -MergeHtmlExtensions -OutputCsv .\examples\sample-output.csv
```

File: [examples/sample-output.csv](examples/sample-output.csv)

```csv
"Name","ExecutionCount","AverageSeconds","MinimumSeconds","MaximumSeconds","TotalSeconds"
"invoice","3","15","12","18","45"
"report.w","1","30","30","30","30"
"login.p","2","8","7","9","16"
```

## Notes

- The script uses the regex pattern `Fin:\s*(Name)\s+(Seconds)\s+<[-]+>` internally to extract entries.
- When `-MergeHtmlExtensions` is enabled, names are converted to lowercase and `.htm` / `.html` are grouped as the same base name.
- If your logs use a specific encoding, you can override detection with `-Encoding`.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE).
