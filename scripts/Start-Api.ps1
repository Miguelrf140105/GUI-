param([switch]$LocalHttp,[switch]$WindowsAuth,[string]$AuthDllDirectory)
$ErrorActionPreference = 'Stop'
$guiRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath (Join-Path $guiRoot 'gui-backend')
if ($WindowsAuth) {
 if (-not $env:GUI_DB_URL -or $env:GUI_DB_URL -notmatch '(?i)(^|;)integratedSecurity=true(;|$)') {
  throw 'Para WindowsAuth define GUI_DB_URL con integratedSecurity=true.'
 }
 if (-not $AuthDllDirectory) { $AuthDllDirectory = Join-Path $guiRoot '.runtime\sqljdbc-auth' }
 $guiAuthDll = Join-Path $AuthDllDirectory 'mssql-jdbc_auth-12.4.2.x64.dll'
 if (-not (Test-Path -LiteralPath $guiAuthDll)) { throw 'Falta la DLL de Microsoft. Ejecuta primero .\scripts\Prepare-WindowsAuth.ps1.' }
 $env:PATH = (Resolve-Path -LiteralPath $AuthDllDirectory).Path + ';' + $env:PATH
 $env:GUI_DB_USER = ''
 $env:GUI_DB_PASSWORD = ''
} elseif ($env:SPRING_PROFILES_ACTIVE -notmatch '(^|,)\s*jndi\s*(,|$)' -and -not $env:GUI_DB_PASSWORD) { throw 'Define GUI_DB_PASSWORD o usa -WindowsAuth para autenticación Windows.' }
if ($LocalHttp) { $env:GUI_SECURE_COOKIE = 'false' }
& .\mvnw.cmd clean spring-boot:run
exit $LASTEXITCODE
