-- Contratos SQL de GUI por módulo: CON_ consulta; SQL_ operación.
-- SQL Server 2014. Ejecutar con sqlcmd -b después de las migraciones 41, 42 y 43.
-- No renumera IDs, no modifica tablas/datos ni reemplaza los SP internos.
-- La autorización, el alcance, la auditoría y la atomicidad siguen en los SP internos.
:ON ERROR EXIT
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
IF OBJECT_ID(N'INV.sp_ActivoEditar',N'P') IS NULL OR OBJECT_ID(N'INV.sp_ConfiguracionListar',N'P') IS NULL
 THROW 51000,N'Primero aplique las migraciones 42 y 43 en la base de destino.',1;
BEGIN TRANSACTION;
GO

-- INV.CON_ACTIVO: 1=INV.sp_ActivoPorQR; 2=INV.sp_Kardex_ObtenerHistorialProducto; 3=INV.sp_Especificaciones; 4=INV.sp_ActivoBuscar; 5=INV.sp_ActivoEdicionObtener; 6=INV.sp_ActivoEdicionCampos
IF OBJECT_ID(N'INV.CON_ACTIVO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_ACTIVO AS RETURN;');
GO
ALTER PROCEDURE INV.CON_ACTIVO
 @tipo INT,
 @usuario INT=NULL,
 @token UNIQUEIDENTIFIER=NULL,
 @activo INT=NULL,
 @consulta NVARCHAR(200)=NULL,
 @familia INT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2,3,4,5,6)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ActivoPorQR @usuario=@usuario,@token=@token;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_Kardex_ObtenerHistorialProducto @usuario=@usuario,@activo=@activo;
   RETURN;
  END
  ELSE IF @tipo=3
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_Especificaciones @usuario=@usuario,@activo=@activo;
   RETURN;
  END
  ELSE IF @tipo=4
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ActivoBuscar @usuario=@usuario,@consulta=@consulta;
   RETURN;
  END
  ELSE IF @tipo=5
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ActivoEdicionObtener @usuario=@usuario,@activo=@activo;
   RETURN;
  END
  ELSE IF @tipo=6
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ActivoEdicionCampos @usuario=@usuario,@familia=@familia;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.SQL_ACTIVO: 2=INV.sp_ActivoEditar; 3=INV.sp_ActivoEliminar; 4=INV.sp_ActivoCambiarNombre
IF OBJECT_ID(N'INV.SQL_ACTIVO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_ACTIVO AS RETURN;');
GO
ALTER PROCEDURE INV.SQL_ACTIVO
 @tipo INT,
 @usuario INT=NULL,
 @activo INT=NULL,
 @datos XML=NULL,
 @nombre NVARCHAR(200)=NULL,
 @anterior NVARCHAR(200)=NULL
AS
BEGIN
 SET NOCOUNT ON;
 -- El SP interno administra la transacción; no se agrega un segundo COMMIT.
 SET XACT_ABORT ON;
 IF @tipo IS NULL OR @tipo NOT IN (2,3,4)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ActivoEditar @usuario=@usuario,@activo=@activo,@datos=@datos;
   RETURN;
  END
  ELSE IF @tipo=3
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ActivoEliminar @usuario=@usuario,@activo=@activo;
   RETURN;
  END
  ELSE IF @tipo=4
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ActivoCambiarNombre @usuario=@usuario,@activo=@activo,@nombre=@nombre,@anterior=@anterior;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.CON_CONFIGURACION: 1=INV.sp_ConfiguracionGrupos; 2=INV.sp_ConfiguracionListar
IF OBJECT_ID(N'INV.CON_CONFIGURACION',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_CONFIGURACION AS RETURN;');
GO
ALTER PROCEDURE INV.CON_CONFIGURACION
 @tipo INT,
 @usuario INT=NULL,
 @codigoGrupo NVARCHAR(50)=NULL,
 @offset INT=0,
 @take INT=11
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ConfiguracionGrupos @usuario=@usuario;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ConfiguracionListar @usuario=@usuario,@codigoGrupo=@codigoGrupo,@offset=@offset,@take=@take;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.CON_LISTADO: tipo=INV.sp_Listar
IF OBJECT_ID(N'INV.CON_LISTADO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_LISTADO AS RETURN;');
GO
ALTER PROCEDURE INV.CON_LISTADO
 @tipo INT,
 @usuario INT=NULL,
 @offset INT=0,
 @take INT=11
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (10,30,40,50,60,70,80,90,100,110,120,130,140)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo IN (10,30,40,50,60,70,80,90,100,110,120,130,140)
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_Listar @usuario=@usuario,@modulo=@tipo,@offset=@offset,@take=@take;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.CON_CATALOGO: tipo=INV.sp_Lookup
IF OBJECT_ID(N'INV.CON_CATALOGO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_CATALOGO AS RETURN;');
GO
ALTER PROCEDURE INV.CON_CATALOGO
 @tipo INT,
 @usuario INT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2,3,4,5,6,7,8,9,10,11,12,13)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo IN (1,2,3,4,5,6,7,8,9,10,11,12,13)
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_Lookup @usuario=@usuario,@tipo=@tipo;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.CON_RESUMEN: tipo=INV.sp_Dashboard
IF OBJECT_ID(N'INV.CON_RESUMEN',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_RESUMEN AS RETURN;');
GO
ALTER PROCEDURE INV.CON_RESUMEN
 @tipo INT,
 @usuario INT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo IN (1,2)
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_Dashboard @usuario=@usuario,@vista=@tipo;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.SQL_REGISTRO: tipo=INV.sp_Gestionar
IF OBJECT_ID(N'INV.SQL_REGISTRO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_REGISTRO AS RETURN;');
GO
ALTER PROCEDURE INV.SQL_REGISTRO
 @tipo INT,
 @usuario INT=NULL,
 @datos XML=NULL,
 @resultadoId BIGINT=NULL OUTPUT,
 @devolver BIT=1
AS
BEGIN
 SET NOCOUNT ON;
 -- El SP interno administra la transacción; no se agrega un segundo COMMIT.
 SET XACT_ABORT ON;
 IF @tipo IS NULL OR @tipo NOT IN (202,302,402,403,404,405,502,503,602,702,703,704,1002,1102,1103,1303,1403)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo IN (202,302,402,403,404,405,502,503,602,702,703,704,1002,1102,1103,1303,1403)
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_Gestionar @usuario=@usuario,@accion=@tipo,@datos=@datos,@resultadoId=@resultadoId OUTPUT,@devolver=@devolver;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.CON_INGRESO: tipo=INV.sp_IngresoDetalle
IF OBJECT_ID(N'INV.CON_INGRESO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_INGRESO AS RETURN;');
GO
ALTER PROCEDURE INV.CON_INGRESO
 @tipo INT,
 @usuario INT=NULL,
 @id INT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2,3)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo IN (1,2,3)
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_IngresoDetalle @usuario=@usuario,@id=@id,@vista=@tipo;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.CON_PROVEEDOR: 1=INV.sp_ProveedorPorDocumento
IF OBJECT_ID(N'INV.CON_PROVEEDOR',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_PROVEEDOR AS RETURN;');
GO
ALTER PROCEDURE INV.CON_PROVEEDOR
 @tipo INT,
 @usuario INT=NULL,
 @documento NVARCHAR(30)=NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ProveedorPorDocumento @usuario=@usuario,@documento=@documento;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.SQL_INVENTARIO: 1=INV.sp_InventarioRegistrar
IF OBJECT_ID(N'INV.SQL_INVENTARIO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_INVENTARIO AS RETURN;');
GO
ALTER PROCEDURE INV.SQL_INVENTARIO
 @tipo INT,
 @usuario INT=NULL,
 @datos XML=NULL
AS
BEGIN
 SET NOCOUNT ON;
 -- El SP interno administra la transacción; no se agrega un segundo COMMIT.
 SET XACT_ABORT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_InventarioRegistrar @usuario=@usuario,@datos=@datos;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.CON_SERVICIO: tipo=INV.sp_ContextoServicio
IF OBJECT_ID(N'INV.CON_SERVICIO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_SERVICIO AS RETURN;');
GO
ALTER PROCEDURE INV.CON_SERVICIO
 @tipo INT,
 @usuario INT=NULL,
 @id BIGINT=NULL,
 @clave UNIQUEIDENTIFIER=NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2,3,4)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo IN (1,2,3,4)
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ContextoServicio @usuario=@usuario,@vista=@tipo,@id=@id,@clave=@clave;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.SQL_MOVIMIENTO: 1=INV.sp_LoteMovimientoReservar; 2=INV.sp_MovimientoVincularLote
IF OBJECT_ID(N'INV.SQL_MOVIMIENTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_MOVIMIENTO AS RETURN;');
GO
ALTER PROCEDURE INV.SQL_MOVIMIENTO
 @tipo INT,
 @usuario INT=NULL,
 @clave UNIQUEIDENTIFIER=NULL,
 @huella CHAR(64)=NULL,
 @movimiento BIGINT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 -- El SP interno administra la transacción; no se agrega un segundo COMMIT.
 SET XACT_ABORT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_LoteMovimientoReservar @usuario=@usuario,@clave=@clave,@huella=@huella;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_MovimientoVincularLote @usuario=@usuario,@clave=@clave,@movimiento=@movimiento;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.CON_EGRESO: tipo=INV.sp_Egresos
IF OBJECT_ID(N'INV.CON_EGRESO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_EGRESO AS RETURN;');
GO
ALTER PROCEDURE INV.CON_EGRESO
 @tipo INT,
 @usuario INT=NULL,
 @id BIGINT=NULL,
 @offset INT=0,
 @take INT=11
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2,3)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo IN (1,2,3)
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_Egresos @usuario=@usuario,@vista=@tipo,@id=@id,@offset=@offset,@take=@take;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.SQL_EGRESO: 1=INV.sp_EgresoDocumento
IF OBJECT_ID(N'INV.SQL_EGRESO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_EGRESO AS RETURN;');
GO
ALTER PROCEDURE INV.SQL_EGRESO
 @tipo INT,
 @usuario INT=NULL,
 @id BIGINT=NULL,
 @documento INT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 -- El SP interno administra la transacción; no se agrega un segundo COMMIT.
 SET XACT_ABORT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_EgresoDocumento @usuario=@usuario,@id=@id,@documento=@documento;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.CON_DEPRECIACION: 1=INV.sp_PoliticasDepreciacion; 2=INV.sp_ValoracionObtener
IF OBJECT_ID(N'INV.CON_DEPRECIACION',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_DEPRECIACION AS RETURN;');
GO
ALTER PROCEDURE INV.CON_DEPRECIACION
 @tipo INT,
 @usuario INT=NULL,
 @activo INT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_PoliticasDepreciacion @usuario=@usuario;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ValoracionObtener @usuario=@usuario,@activo=@activo;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- INV.SQL_VALORACION: 1=INV.sp_ValoracionInicial
IF OBJECT_ID(N'INV.SQL_VALORACION',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_VALORACION AS RETURN;');
GO
ALTER PROCEDURE INV.SQL_VALORACION
 @tipo INT,
 @usuario INT=NULL,
 @activo INT=NULL,
 @datos XML=NULL
AS
BEGIN
 SET NOCOUNT ON;
 -- El SP interno administra la transacción; no se agrega un segundo COMMIT.
 SET XACT_ABORT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC INV.sp_ValoracionInicial @usuario=@usuario,@activo=@activo,@datos=@datos;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- SEC.CON_USUARIO: 1=SEC.sp_VersionClave; 2=SEC.sp_Login; 3=SEC.sp_Identidad; 4=SEC.sp_UsuarioAsignaciones
IF OBJECT_ID(N'SEC.CON_USUARIO',N'P') IS NULL EXEC(N'CREATE PROCEDURE SEC.CON_USUARIO AS RETURN;');
GO
ALTER PROCEDURE SEC.CON_USUARIO
 @tipo INT,
 @usuario INT=NULL,
 @username NVARCHAR(80)=NULL,
 @id INT=NULL,
 @vista INT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2,3,4)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC SEC.sp_VersionClave @usuario=@usuario;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   EXEC SEC.sp_Login @username=@username;
   RETURN;
  END
  ELSE IF @tipo=3
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC SEC.sp_Identidad @usuario=@usuario;
   RETURN;
  END
  ELSE IF @tipo=4
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC SEC.sp_UsuarioAsignaciones @usuario=@usuario,@id=@id,@tipo=@vista;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- SEC.SQL_USUARIO: 1=SEC.sp_UsuarioGuardar; 2=SEC.sp_Bootstrap
IF OBJECT_ID(N'SEC.SQL_USUARIO',N'P') IS NULL EXEC(N'CREATE PROCEDURE SEC.SQL_USUARIO AS RETURN;');
GO
ALTER PROCEDURE SEC.SQL_USUARIO
 @tipo INT,
 @usuario INT=NULL,
 @id INT=NULL,
 @username NVARCHAR(80)=NULL,
 @nombre NVARCHAR(150)=NULL,
 @correo NVARCHAR(150)=NULL,
 @hash VARCHAR(100)=NULL,
 @estado INT=NULL,
 @roles XML=NULL,
 @alcances XML=NULL,
 @global BIT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 -- El SP interno administra la transacción; no se agrega un segundo COMMIT.
 SET XACT_ABORT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC SEC.sp_UsuarioGuardar @actor=@usuario,@id=@id,@username=@username,@nombre=@nombre,@correo=@correo,@hash=@hash,@estado=@estado,@roles=@roles,@alcances=@alcances,@global=@global;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   EXEC SEC.sp_Bootstrap @username=@username,@nombre=@nombre,@correo=@correo,@hash=@hash;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- SEC.CON_ROL: 1=SEC.sp_RolPermisos
IF OBJECT_ID(N'SEC.CON_ROL',N'P') IS NULL EXEC(N'CREATE PROCEDURE SEC.CON_ROL AS RETURN;');
GO
ALTER PROCEDURE SEC.CON_ROL
 @tipo INT,
 @usuario INT=NULL,
 @rol INT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC SEC.sp_RolPermisos @usuario=@usuario,@rol=@rol;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- SEC.SQL_RECUPERACION: 1=SEC.sp_RecuperacionSolicitar; 2=SEC.sp_RecuperacionIntentar; 3=SEC.sp_RecuperacionCompletar
IF OBJECT_ID(N'SEC.SQL_RECUPERACION',N'P') IS NULL EXEC(N'CREATE PROCEDURE SEC.SQL_RECUPERACION AS RETURN;');
GO
ALTER PROCEDURE SEC.SQL_RECUPERACION
 @tipo INT,
 @correo NVARCHAR(150)=NULL,
 @solicitud UNIQUEIDENTIFIER=NULL,
 @hash VARBINARY(32)=NULL,
 @clave VARCHAR(100)=NULL
AS
BEGIN
 SET NOCOUNT ON;
 -- El SP interno administra la transacción; no se agrega un segundo COMMIT.
 SET XACT_ABORT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2,3)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   EXEC SEC.sp_RecuperacionSolicitar @correo=@correo,@solicitud=@solicitud,@hash=@hash;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   EXEC SEC.sp_RecuperacionIntentar @solicitud=@solicitud,@hash=@hash;
   RETURN;
  END
  ELSE IF @tipo=3
  BEGIN
   EXEC SEC.sp_RecuperacionCompletar @solicitud=@solicitud,@hash=@hash,@clave=@clave;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- DOC.CON_ADJUNTO: 1=DOC.sp_Adjuntos; 2=DOC.sp_AdjuntoLeer
IF OBJECT_ID(N'DOC.CON_ADJUNTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE DOC.CON_ADJUNTO AS RETURN;');
GO
ALTER PROCEDURE DOC.CON_ADJUNTO
 @tipo INT,
 @usuario INT=NULL,
 @documento INT=NULL,
 @activo INT=NULL,
 @id UNIQUEIDENTIFIER=NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC DOC.sp_Adjuntos @usuario=@usuario,@documento=@documento,@activo=@activo;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC DOC.sp_AdjuntoLeer @usuario=@usuario,@id=@id;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- DOC.SQL_ADJUNTO: 1=DOC.sp_AdjuntoGuardar
IF OBJECT_ID(N'DOC.SQL_ADJUNTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE DOC.SQL_ADJUNTO AS RETURN;');
GO
ALTER PROCEDURE DOC.SQL_ADJUNTO
 @tipo INT,
 @usuario INT=NULL,
 @id UNIQUEIDENTIFIER=NULL,
 @documento INT=NULL,
 @activo INT=NULL,
 @nombre NVARCHAR(255)=NULL,
 @mime VARCHAR(80)=NULL,
 @tamano INT=NULL,
 @sha256 CHAR(64)=NULL,
 @contenido VARBINARY(MAX)=NULL
AS
BEGIN
 SET NOCOUNT ON;
 -- El SP interno administra la transacción; no se agrega un segundo COMMIT.
 SET XACT_ABORT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC DOC.sp_AdjuntoGuardar @usuario=@usuario,@id=@id,@documento=@documento,@activo=@activo,@nombre=@nombre,@mime=@mime,@tamano=@tamano,@sha256=@sha256,@contenido=@contenido;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- DOC.CON_FOTO: 1=DOC.sp_ProductoFotos; 2=DOC.sp_ProductoFotoLeer
IF OBJECT_ID(N'DOC.CON_FOTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE DOC.CON_FOTO AS RETURN;');
GO
ALTER PROCEDURE DOC.CON_FOTO
 @tipo INT,
 @usuario INT=NULL,
 @producto INT=NULL,
 @id UNIQUEIDENTIFIER=NULL,
 @esMiniatura BIT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC DOC.sp_ProductoFotos @usuario=@usuario,@producto=@producto;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC DOC.sp_ProductoFotoLeer @usuario=@usuario,@id=@id,@miniatura=@esMiniatura;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- DOC.SQL_FOTO: 1=DOC.sp_ProductoFotoGuardar; 2=DOC.sp_ProductoFotoCambiar
IF OBJECT_ID(N'DOC.SQL_FOTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE DOC.SQL_FOTO AS RETURN;');
GO
ALTER PROCEDURE DOC.SQL_FOTO
 @tipo INT,
 @usuario INT=NULL,
 @producto INT=NULL,
 @id UNIQUEIDENTIFIER=NULL,
 @nombre NVARCHAR(200)=NULL,
 @sha CHAR(64)=NULL,
 @ancho INT=NULL,
 @alto INT=NULL,
 @contenido VARBINARY(MAX)=NULL,
 @miniatura VARBINARY(MAX)=NULL,
 @accion VARCHAR(10)=NULL
AS
BEGIN
 SET NOCOUNT ON;
 -- El SP interno administra la transacción; no se agrega un segundo COMMIT.
 SET XACT_ABORT ON;
 IF @tipo IS NULL OR @tipo NOT IN (1,2)
  THROW 51002,N'Tipo de operación no válido.',1;
 BEGIN TRY
  IF @tipo=1
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC DOC.sp_ProductoFotoGuardar @usuario=@usuario,@producto=@producto,@id=@id,@nombre=@nombre,@sha=@sha,@ancho=@ancho,@alto=@alto,@contenido=@contenido,@miniatura=@miniatura;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   EXEC DOC.sp_ProductoFotoCambiar @usuario=@usuario,@producto=@producto,@id=@id,@accion=@accion;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO
COMMIT TRANSACTION;
GO
