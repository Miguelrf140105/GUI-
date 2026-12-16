param([string]$NodeExecutable = 'node.exe')
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$nodeVersion = (& $NodeExecutable --version | Out-String).Trim()
if ($nodeVersion -notmatch '^v16\.') { throw 'La version existente de Angular 13 requiere Node 16. Indica -NodeExecutable con su ruta.' }
$frontend = Join-Path $root 'gui-frontend'
if (!(Test-Path (Join-Path $frontend 'node_modules\@angular\cli\bin\ng.js'))) { throw 'Ejecuta npm ci en gui-frontend usando Node 16 y npm 8.' }
Push-Location $frontend
try {
    & $NodeExecutable '.\node_modules\@angular\cli\bin\ng.js' test --watch=false --browsers=ChromeHeadless
    if ($LASTEXITCODE -ne 0) { throw 'Fallaron las pruebas Angular.' }
    & $NodeExecutable '.\node_modules\@angular\cli\bin\ng.js' build
    if ($LASTEXITCODE -ne 0) { throw 'Fallo la compilacion Angular.' }
} finally { Pop-Location }
Push-Location (Join-Path $root 'gui-backend')
try {
    $arguments = @('-B', 'clean', 'package', '-Ptomcat9-bundle')
    & '.\mvnw.cmd' @arguments
    if ($LASTEXITCODE -ne 0) { throw 'Fallo la compilacion o las pruebas Java.' }
    Write-Host 'WAR completo: gui-backend\target\ROOT.war. Requiere Tomcat 9 y Java 17.'
} finally { Pop-Location }
