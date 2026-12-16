param([Parameter(Mandatory=$true)][string]$Server,[string]$SqlUser,[switch]$TrustLocalCertificate)
$ErrorActionPreference = 'Stop'
$guiRoot = Split-Path -Parent $PSScriptRoot
# Validar el paquete completo antes de conectarse o crear una base.
$guiScripts = @('00-create-databases.sql','01-schema.sql','02-seed.sql','03-procedures.sql','04-security-and-files.sql','05-dashboard.sql','07-service-context.sql','15-correlativos-lotes.sql','17-inventario-unificado.sql','19-inventario-sin-precios.sql','20-especificaciones-por-tipo.sql','21-proveedor-por-documento.sql','22-ubicacion-responsable.sql','24-ubicacion-estado.sql','25-editar-nombre-activo.sql','26-movimientos-lote.sql','27-ubicaciones-codigo-automatico.sql','28-ubicaciones-eliminacion-segura.sql','29-edicion-eliminacion-solo-administradores.sql','30-opciones-xml-listado-usuarios.sql','31-dashboard-movimientos-solicitudes.sql','32-proveedores-borrado-logico.sql','33-ingresos-codigo-y-unidades.sql','34-anulacion-ingresos-unidades.sql','35-correlativo-ingreso-independiente.sql','36-egresos-definitivos.sql','37-fotos-productos.sql','38-activos-borrado-logico.sql','39-recuperacion-contrasena.sql','40-correo-unico-seguro.sql','41-precio-depreciacion.sql','42-edicion-completa-activo.sql','43-configuracion-filtros-por-grupo.sql','44-contratos-sql-por-modulo.sql','45-implementacion-directa-por-tipo.sql','46-convencion-bdkm.sql','47-procedimientos-por-entidad.sql','48-consulta-equipos-por-ubicacion.sql')
$guiMissing = @($guiScripts | Where-Object { -not (Test-Path -LiteralPath (Join-Path $guiRoot ('gui-backend\database\' + $_))) })
if ($guiMissing.Count -gt 0) { throw ('Faltan scripts de instalación: ' + ($guiMissing -join ', ') + '. Restaure el paquete base completo; no se modificó ninguna base.') }

if (-not (Get-Command sqlcmd -ErrorAction SilentlyContinue)) { throw 'Instala sqlcmd o ejecuta los scripts numerados desde SSMS.' }
$guiSqlArgs = @('-S',$Server,'-b','-r','1','-f','65001')
if ($SqlUser) {
 if (-not $env:SQLCMDPASSWORD) { throw 'Define SQLCMDPASSWORD antes de ejecutar con SqlUser. No se pasa la contraseña como argumento.' }
 $guiSqlArgs += @('-U',$SqlUser)
} else { $guiSqlArgs += '-E' }
if ($TrustLocalCertificate) { $guiSqlArgs += '-C' }
$guiVersionResult = & sqlcmd @guiSqlArgs -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(INT, PARSENAME(CONVERT(VARCHAR(40),SERVERPROPERTY('ProductVersion')),4));"
if ($LASTEXITCODE -ne 0) { throw 'No se pudo consultar la versión de SQL Server.' }
$guiMajorVersion = 0
if (-not [int]::TryParse(($guiVersionResult -join '').Trim(), [ref]$guiMajorVersion)) { throw 'No se pudo interpretar la versión de SQL Server.' }
if ($guiMajorVersion -lt 12) { throw 'GUI requiere SQL Server 2014 (12.x) o posterior. No se ha creado ninguna base. Use una instancia compatible.' }
$guiExists = & sqlcmd @guiSqlArgs -h -1 -W -Q "SET NOCOUNT ON; SELECT CASE WHEN DB_ID(N'GUI_BP') IS NULL AND DB_ID(N'GUI_BF') IS NULL THEN 0 ELSE 1 END;"
if ($LASTEXITCODE -ne 0) { throw 'No se pudo conectar a SQL Server.' }
if (($guiExists -join '').Trim() -ne '0') { throw 'GUI_BP o GUI_BF ya existe. No se instala sobre bases existentes. Revisa docs/MIGRACION.md.' }
foreach ($guiFile in $guiScripts) {
 Write-Host ('Aplicando ' + $guiFile)
 & sqlcmd @guiSqlArgs -i (Join-Path $guiRoot ('gui-backend\database\' + $guiFile))
 if ($LASTEXITCODE -ne 0) { throw ('Falló ' + $guiFile + '. La instalación queda incompleta; revisa el error en SSMS antes de continuar.') }
}
Write-Host 'Esquema instalado. Crea el login runtime de mínimos permisos siguiendo README.md; luego configura el administrador inicial.'
