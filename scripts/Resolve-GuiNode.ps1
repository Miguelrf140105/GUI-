# Angular 13 utiliza Node 16 en este proyecto, sin cambiar el runtime global del equipo.
function Get-GuiNode([string]$Root) {
    $guiNode = Join-Path $Root '.runtime\node16\node.exe'
    if (-not (Test-Path -LiteralPath $guiNode)) { $guiNode = (Get-Command node.exe -ErrorAction Stop).Source }
    $guiVersion = & $guiNode --version
    if ($guiVersion -notmatch '^v16\.') { throw 'GUI replica Angular 13 de KSMM. Usa Node 16.20.2 o el runtime portable preparado en .runtime\node16.' }
    return $guiNode
}
