param([switch]$Check)
$ErrorActionPreference = 'Stop'
$guiRoot = Split-Path -Parent $PSScriptRoot
$guiToolDir = Join-Path $guiRoot '.runtime\java-format'
$guiFormatter = Join-Path $guiToolDir 'google-java-format-1.24.0-all-deps.jar'

Push-Location -LiteralPath (Join-Path $guiRoot 'gui-backend')
try {
    if (-not (Test-Path -LiteralPath $guiFormatter)) {
        # Herramienta de desarrollo; no se agrega al classpath de la aplicación.
        & .\mvnw.cmd dependency:copy '-Dartifact=com.google.googlejavaformat:google-java-format:1.24.0:jar:all-deps' "-DoutputDirectory=$guiToolDir"
        if ($LASTEXITCODE -ne 0) {
            throw 'No se pudo descargar el formateador Java.'
        }
    }

    $guiSources = @(Get-ChildItem -LiteralPath (Join-Path $guiRoot 'gui-backend\src') -Recurse -Filter '*.java' | Select-Object -ExpandProperty FullName)
    $guiOptions = @('--aosp', '--skip-reflowing-long-strings')
    if ($Check) {
        $guiOptions += @('--dry-run', '--set-exit-if-changed')
    } else {
        $guiOptions += '--replace'
    }

    & java -jar $guiFormatter @guiOptions @guiSources
    if ($LASTEXITCODE -ne 0) {
        throw 'Hay archivos pendientes de formato o el formateador encontró un error.'
    }
} finally {
    Pop-Location
}
