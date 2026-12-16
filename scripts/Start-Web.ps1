$ErrorActionPreference='Stop'
$guiRoot=Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Resolve-GuiNode.ps1')
$guiNode=Get-GuiNode $guiRoot
Push-Location -LiteralPath (Join-Path $guiRoot 'gui-frontend')
try { & $guiNode '.\node_modules\@angular\cli\bin\ng.js' serve --host localhost --port 4200 --proxy-config proxy.conf.json }
finally { Pop-Location }
exit $LASTEXITCODE
