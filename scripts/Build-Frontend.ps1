$ErrorActionPreference='Stop'
$guiRoot=Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Resolve-GuiNode.ps1')
$guiNode=Get-GuiNode $guiRoot
Push-Location -LiteralPath (Join-Path $guiRoot 'gui-frontend')
try {
    & $guiNode '.\node_modules\@angular\cli\bin\ng.js' build
    if($LASTEXITCODE -ne 0){throw 'Fallo la compilacion Angular.'}
} finally {Pop-Location}
Write-Host 'Frontend compilado: gui-frontend/dist/gui. No modifica el backend.'
