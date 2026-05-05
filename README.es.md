# webspeed-log-analyzer

[English version](README.md)

Utilidad en PowerShell para analizar logs de ejecución de WebSpeed y generar estadísticas de tiempo por archivo o procedimiento.

`webspeed-log-analyzer` lee uno o varios archivos de log de texto, extrae entradas con formato `Fin: Nombre 15 <--->`, las agrupa por nombre de archivo o procedimiento y calcula cantidad de ejecuciones, duración promedio, mínimo, máximo y tiempo total acumulado.

## Descripción corta del proyecto

Analiza logs de ejecución de WebSpeed y genera estadísticas de tiempo por archivo en consola o CSV.

## Características

- Lee uno o varios archivos de log de texto.
- Soporta directorios y archivos individuales como entrada.
- Extrae nombre de ejecución y duración desde líneas `Fin:`.
- Agrupa resultados por nombre de archivo o procedimiento.
- Calcula cantidad de ejecuciones, promedio, mínimo, máximo y total en segundos.
- Permite unificar `.htm` y `.html` en una misma clave de agrupación.
- Muestra una tabla resumen en consola.
- Exporta resultados a CSV.

## Estructura del repositorio

```text
webspeed-log-analyzer/
├─ analyze-webspeed-logs.ps1
├─ README.md
├─ README.es.md
├─ LICENSE
├─ .gitignore
└─ examples/
   ├─ sample-log.txt
   └─ sample-output.csv
```

## Requisitos

- PowerShell 5.1 o superior
- Archivos de log de texto con líneas que sigan este patrón:

```text
Fin: SomeFile.htm 15 <---> 
```

## Parámetros

| Parámetro | Tipo | Predeterminado | Descripción |
| --- | --- | --- | --- |
| `-Path` | `string[]` | `.` | Uno o más archivos o directorios de entrada. |
| `-Filter` | `string` | `*.txt` | Filtro de archivos usado cuando la ruta apunta a un directorio. |
| `-Recurse` | `switch` | `False` | Busca en directorios de forma recursiva. |
| `-MergeHtmlExtensions` | `switch` | `False` | Trata `.htm` y `.html` como el mismo nombre agrupado. |
| `-OutputCsv` | `string` | vacío | Exporta el resumen a un archivo CSV. |
| `-Encoding` | `string` | `Auto` | Codificación de entrada. Valores soportados: `Auto`, `Ascii`, `BigEndianUnicode`, `Default`, `Oem`, `Unicode`, `Utf8`, `Utf32`. |

El script también incluye aliases en español:

- `-Ruta` para `-Path`
- `-Filtro` para `-Filter`
- `-Recursivo` para `-Recurse`
- `-UnificarHtmHtml` para `-MergeHtmlExtensions`
- `-SalidaCsv` para `-OutputCsv`
- `-Codificacion` para `-Encoding`

## Uso

Analizar todos los archivos `.txt` del directorio actual:

```powershell
.\analyze-webspeed-logs.ps1
```

Si Windows bloquea la ejecución de scripts locales, ejecutarlo así:

```powershell
powershell -ExecutionPolicy Bypass -File .\analyze-webspeed-logs.ps1
```

Analizar un directorio específico:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\logs
```

Analizar de forma recursiva y exportar a CSV:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\logs -Filter *.log -Recurse -OutputCsv .\output\summary.csv
```

Unificar `.htm` y `.html` antes de agrupar:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\logs -MergeHtmlExtensions
```

Analizar entradas mixtas: directorios y archivos individuales:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\logs, .\archive\run-01.txt -Filter *.txt
```

Usar los parámetros compatibles en español:

```powershell
.\analyze-webspeed-logs.ps1 -Ruta .\logs -Filtro *.txt -UnificarHtmHtml -SalidaCsv .\salida\resumen.csv
```

## Ejemplo de entrada

Archivo: [examples/sample-log.txt](examples/sample-log.txt)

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

## Ejemplo de salida en consola

Comando:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\examples\sample-log.txt -MergeHtmlExtensions
```

Salida:

```text
Name    ExecutionCount AverageSeconds MinimumSeconds MaximumSeconds TotalSeconds
----    -------------- -------------- -------------- -------------- ------------
invoice               3             15             12             18           45
report.w              1             30             30             30           30
login.p               2              8              7              9           16
```

## Ejemplo de salida CSV

Comando:

```powershell
.\analyze-webspeed-logs.ps1 -Path .\examples\sample-log.txt -MergeHtmlExtensions -OutputCsv .\examples\sample-output.csv
```

Archivo: [examples/sample-output.csv](examples/sample-output.csv)

```csv
"Name","ExecutionCount","AverageSeconds","MinimumSeconds","MaximumSeconds","TotalSeconds"
"invoice","3","15","12","18","45"
"report.w","1","30","30","30","30"
"login.p","2","8","7","9","16"
```

## Notas

- El script usa internamente el patrón regex `Fin:\s*(Name)\s+(Seconds)\s+<[-]+>` para extraer entradas.
- Cuando `-MergeHtmlExtensions` está habilitado, los nombres se convierten a minúsculas y `.htm` / `.html` se agrupan como el mismo nombre base.
- Si tus logs usan una codificación específica, podés sobrescribir la detección automática con `-Encoding`.

## Licencia

Este proyecto está licenciado bajo la licencia MIT. Ver [LICENSE](LICENSE).
