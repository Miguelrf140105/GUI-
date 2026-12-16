$ErrorActionPreference = 'Stop'
$guiRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath (Join-Path $guiRoot 'gui-backend')
$guiAuthDir = Join-Path $guiRoot '.runtime\sqljdbc-auth'
$guiAuthDll = Join-Path $guiAuthDir 'mssql-jdbc_auth-12.4.2.x64.dll'
if (Test-Path -LiteralPath $guiAuthDll) { Write-Host ('DLL disponible: ' + $guiAuthDll); exit 0 }
# Artefacto oficial de Microsoft en Maven Central; coincide con el driver fijado en pom.xml.
& .\mvnw.cmd dependency:copy '-Dartifact=com.microsoft.sqlserver:mssql-jdbc_auth:12.4.2.x64:dll' "-DoutputDirectory=$guiAuthDir"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $guiAuthDll)) { throw 'No se pudo preparar la DLL de autenticación Windows.' }
Write-Host ('DLL disponible: ' + $guiAuthDll)
Write-Host 'Start-Api.ps1 -WindowsAuth la carga en el proceso; no modifica el PATH global de Windows.'
