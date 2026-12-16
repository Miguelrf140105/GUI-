$ErrorActionPreference='Stop'
$guiRoot=Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Resolve-GuiNode.ps1')
$guiNode=Get-GuiNode $guiRoot
Push-Location -LiteralPath (Join-Path $guiRoot 'gui-frontend')
try {
 & $guiNode '.\node_modules\@angular\cli\bin\ng.js' build
 if ($LASTEXITCODE -ne 0) { throw 'Fallo la compilacion Angular.' }
 if (-not $env:CHROME_BIN) {
  $guiEdge=Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe'
  if (Test-Path -LiteralPath $guiEdge) { $env:CHROME_BIN=$guiEdge }
 }
 & $guiNode '.\node_modules\@angular\cli\bin\ng.js' test --watch=false --browsers=ChromeHeadless
 if ($LASTEXITCODE -ne 0) { throw 'Fallaron las pruebas Angular.' }
} finally { Pop-Location }
Push-Location -LiteralPath (Join-Path $guiRoot 'gui-backend')
try { & .\mvnw.cmd clean package; if ($LASTEXITCODE -ne 0) { throw 'Fallo la verificacion Java.' } } finally { Pop-Location }
