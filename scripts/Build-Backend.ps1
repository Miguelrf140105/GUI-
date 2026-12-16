$ErrorActionPreference='Stop'
$guiRoot=Split-Path -Parent $PSScriptRoot
Push-Location -LiteralPath (Join-Path $guiRoot 'gui-backend')
try {
    & .\mvnw.cmd clean package
    if($LASTEXITCODE -ne 0){throw 'Fallo la compilacion o las pruebas del backend.'}
} finally {Pop-Location}
Write-Host 'Backend compilado: gui-backend/target/ROOT.war. No incluye Angular.'
