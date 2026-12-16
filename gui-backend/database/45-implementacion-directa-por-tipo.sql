-- Implementaciones CON_/SQL_ por tipo, con consultas y operaciones en sus ramas.
-- Requiere 44. No altera tablas, datos, permisos ni las reglas de negocio.
-- Los puntos de entrada sp_ anteriores quedan como adaptadores de compatibilidad.
-- Mantener sqlcmd -b: todo el cambio de procedimientos se confirma de forma atómica.
:ON ERROR EXIT
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
IF OBJECT_ID(N'INV.CON_ACTIVO',N'P') IS NULL THROW 51000,N'Primero aplique la migración 44.',1;
BEGIN TRANSACTION;
GO

-- Contrato público: DOC.CON_ADJUNTO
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
   -- Implementación de DOC.sp_Adjuntos; conserva validación, alcance y transacción.
BEGIN SET NOCOUNT ON;
 IF (@documento IS NOT NULL AND DOC.fnPuedeDocumento(@usuario,@documento)=0) OR (@activo IS NOT NULL AND (SEC.fnTienePermiso(@usuario,701)=0 OR SEC.fnPuedeActivo(@usuario,@activo)=0)) THROW 51003,N'Recurso fuera de alcance.',1;
 SELECT ID_ADJUNTO id,NOMBRE name,MIME mime,TAMANO size FROM DOC.ADJUNTO
 WHERE (@documento IS NOT NULL AND ID_DOCUMENTO=@documento) OR (@activo IS NOT NULL AND ID_ACTIVO=@activo);
END;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de DOC.sp_AdjuntoLeer; conserva validación, alcance y transacción.
BEGIN SET NOCOUNT ON;
 DECLARE @op2_documento INT,@op2_activo INT;
 SELECT @op2_documento=ID_DOCUMENTO,@op2_activo=ID_ACTIVO FROM DOC.ADJUNTO WHERE ID_ADJUNTO=@id;
 IF SEC.fnTienePermiso(@usuario,701)=0 OR (@op2_documento IS NOT NULL AND DOC.fnPuedeDocumento(@usuario,@op2_documento)=0) OR (@op2_activo IS NOT NULL AND SEC.fnPuedeActivo(@usuario,@op2_activo)=0) THROW 51003,N'Recurso fuera de alcance.',1;
 SELECT a.NOMBRE name,a.MIME mime,b.CONTENIDO content FROM DOC.ADJUNTO a JOIN GUI_BF.dbo.ADJUNTO_BINARIO b ON b.ID_ADJUNTO=a.ID_ADJUNTO WHERE a.ID_ADJUNTO=@id;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: DOC.CON_FOTO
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
   -- Implementación de DOC.sp_ProductoFotos; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF DOC.fnPuedeProductoFoto(@usuario,@producto)=0 THROW 51003,N'Producto fuera de alcance.',1;
 SELECT ID_FOTO id,NOMBRE name,TAMANO size,TAMANO_MINIATURA thumbnailSize,ANCHO width,ALTO height,PRINCIPAL isCover
 FROM DOC.FOTO_PRODUCTO WHERE ID_ITEM=@producto AND ESTADO_REGISTRO=1 ORDER BY PRINCIPAL DESC,FECHA,ID_FOTO;
END;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de DOC.sp_ProductoFotoLeer; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 DECLARE @op2_producto INT;
 SELECT @op2_producto=ID_ITEM FROM DOC.FOTO_PRODUCTO WHERE ID_FOTO=@id AND ESTADO_REGISTRO=1;
 IF @op2_producto IS NULL THROW 51004,N'Foto inexistente.',1;
 IF DOC.fnPuedeProductoFoto(@usuario,@op2_producto)=0 THROW 51003,N'Producto fuera de alcance.',1;
 SELECT CASE WHEN @esMiniatura=1 THEN b.MINIATURA ELSE b.CONTENIDO END content
 FROM GUI_BF.dbo.FOTO_PRODUCTO_BINARIO b WHERE b.ID_FOTO=@id;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: DOC.SQL_ADJUNTO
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
   -- Implementación de DOC.sp_AdjuntoGuardar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF SEC.fnTienePermiso(@usuario,702)=0 THROW 51003,N'Permiso insuficiente.',1;
 IF (@documento IS NOT NULL AND DOC.fnPuedeDocumento(@usuario,@documento)=0) OR (@activo IS NOT NULL AND SEC.fnPuedeActivo(@usuario,@activo)=0) THROW 51003,N'Recurso fuera de alcance.',1;
 IF DATALENGTH(@contenido)<>@tamano THROW 51002,N'Tamaño de archivo inválido.',1;
 BEGIN TRY BEGIN TRAN;
 -- Transacción local entre bases en la MISMA instancia. No requiere transacción distribuida.
 INSERT GUI_BF.dbo.ADJUNTO_BINARIO(ID_ADJUNTO,CONTENIDO) VALUES(@id,@contenido);
 INSERT DOC.ADJUNTO(ID_ADJUNTO,ID_DOCUMENTO,ID_ACTIVO,NOMBRE,MIME,TAMANO,SHA256,ID_USUARIO)
 VALUES(@id,@documento,@activo,@nombre,@mime,@tamano,@sha256,@usuario);
 INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO,DETALLE) VALUES(@usuario,70,702,COALESCE(@documento,@activo),N'Adjunto registrado');
 COMMIT; END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: DOC.SQL_FOTO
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
   -- Implementación de DOC.sp_ProductoFotoGuardar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 IF SEC.fnEsAdministrador(@usuario)=0 OR SEC.fnTienePermiso(@usuario,303)=0 OR DOC.fnPuedeProductoFoto(@usuario,@producto)=0
 THROW 51003,N'Solo un administrador puede cambiar las fotos.',1;
 BEGIN TRANSACTION;
 BEGIN TRY
 DECLARE @op1_probe INT,@op1_existente UNIQUEIDENTIFIER,@op1_principal BIT=0;
 -- Una fila por producto serializa cupo, portada y deduplicación.
 SELECT @op1_probe=ID_ITEM FROM INV.ITEM WITH(UPDLOCK,HOLDLOCK) WHERE ID_ITEM=@producto;
 SELECT @op1_existente=ID_FOTO FROM DOC.FOTO_PRODUCTO WHERE ID_ITEM=@producto AND SHA256=@sha AND ESTADO_REGISTRO=1;
 IF @op1_existente IS NOT NULL BEGIN COMMIT;SELECT @op1_existente id;RETURN;END;
 IF (SELECT COUNT(*) FROM DOC.FOTO_PRODUCTO WHERE ID_ITEM=@producto AND ESTADO_REGISTRO=1)>=5
 THROW 51009,N'Cada producto admite hasta cinco fotos.',1;
 IF NOT EXISTS(SELECT 1 FROM DOC.FOTO_PRODUCTO WHERE ID_ITEM=@producto AND ESTADO_REGISTRO=1) SET @op1_principal=1;
 INSERT GUI_BF.dbo.FOTO_PRODUCTO_BINARIO(ID_FOTO,CONTENIDO,MINIATURA) VALUES(@id,@contenido,@miniatura);
 INSERT DOC.FOTO_PRODUCTO(ID_FOTO,ID_ITEM,ID_USUARIO,NOMBRE,SHA256,TAMANO,TAMANO_MINIATURA,ANCHO,ALTO,PRINCIPAL)
 VALUES(@id,@producto,@usuario,@nombre,@sha,DATALENGTH(@contenido),DATALENGTH(@miniatura),@ancho,@alto,@op1_principal);
 INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO,DETALLE) VALUES(@usuario,30,303,@producto,N'Foto de producto añadida: '+CONVERT(NVARCHAR(36),@id));
 COMMIT;SELECT @id id;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK;THROW;END CATCH;
END;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de DOC.sp_ProductoFotoCambiar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 IF SEC.fnEsAdministrador(@usuario)=0 OR SEC.fnTienePermiso(@usuario,303)=0 OR DOC.fnPuedeProductoFoto(@usuario,@producto)=0
 THROW 51003,N'Solo un administrador puede cambiar las fotos.',1;
 IF @accion NOT IN('cover','remove') THROW 51002,N'Acción de foto inválida.',1;
 BEGIN TRANSACTION;
 BEGIN TRY
 DECLARE @op2_probe INT,@op2_principal BIT,@op2_siguiente UNIQUEIDENTIFIER;
 SELECT @op2_probe=ID_ITEM FROM INV.ITEM WITH(UPDLOCK,HOLDLOCK) WHERE ID_ITEM=@producto;
 SELECT @op2_principal=PRINCIPAL FROM DOC.FOTO_PRODUCTO WITH(UPDLOCK,HOLDLOCK) WHERE ID_FOTO=@id AND ID_ITEM=@producto AND ESTADO_REGISTRO=1;
 IF @op2_principal IS NULL THROW 51004,N'Foto inexistente.',1;
 IF @accion='cover'
 BEGIN
 UPDATE DOC.FOTO_PRODUCTO SET PRINCIPAL=0 WHERE ID_ITEM=@producto AND ESTADO_REGISTRO=1 AND PRINCIPAL=1;
 UPDATE DOC.FOTO_PRODUCTO SET PRINCIPAL=1 WHERE ID_FOTO=@id;
 END ELSE BEGIN
 -- Baja lógica: mantiene el binario y el registro en sus mismas tablas.
 UPDATE DOC.FOTO_PRODUCTO SET ESTADO_REGISTRO=2,PRINCIPAL=0 WHERE ID_FOTO=@id;
 IF @op2_principal=1
 BEGIN
 SELECT TOP(1) @op2_siguiente=ID_FOTO FROM DOC.FOTO_PRODUCTO WHERE ID_ITEM=@producto AND ESTADO_REGISTRO=1 ORDER BY FECHA,ID_FOTO;
 UPDATE DOC.FOTO_PRODUCTO SET PRINCIPAL=1 WHERE ID_FOTO=@op2_siguiente;
 END;
 END;
 INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO,DETALLE) VALUES(@usuario,30,303,@producto,N'Foto '+CONVERT(NVARCHAR(10),@accion)+N': '+CONVERT(NVARCHAR(36),@id));
 COMMIT;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK;THROW;END CATCH;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.CON_ACTIVO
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
   -- Implementación de INV.sp_ActivoPorQR; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 DECLARE @op1_activo INT=(SELECT ID_ACTIVO FROM INV.ACTIVO WHERE TOKEN_QR=@token);
 IF @op1_activo IS NULL THROW 51004,N'Activo inexistente.',1;
 IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnPuedeActivo(@usuario,@op1_activo)=0 THROW 51003,N'Activo fuera de su alcance.',1;
 SELECT a.ID_ACTIVO id,a.ID_ITEM productId,(SELECT TOP(1) fp.ID_FOTO FROM DOC.FOTO_PRODUCTO fp WHERE fp.ID_ITEM=a.ID_ITEM AND fp.ESTADO_REGISTRO=1 ORDER BY fp.PRINCIPAL DESC,fp.FECHA,fp.ID_FOTO) photoId,/* GUI_FOTO_PROYECCION */a.CODIGO_PATRIMONIAL code,a.TOKEN_QR token,COALESCE(a.NOMBRE_PRODUCTO,i.DESCRIPCION) name,i.MARCA brand,i.MODELO model,
 f.NOMBRE family,p.VALOR_TEXTO category,a.NUMERO_SERIE serial,u.NOMBRE location,r.NOMBRE responsible,e.DESCRIPCION status,a.ESTADO_REGISTRO stateId,
 (SELECT TOP 1 m.ID_MOVIMIENTO FROM INV.MOVIMIENTO m WHERE m.ID_ACTIVO=a.ID_ACTIVO AND m.ESTADO_REGISTRO IN(201,202,204)) movementId
 FROM INV.ACTIVO a JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM JOIN INV.FAMILIA_PRODUCTO f ON f.ID_FAMILIA=i.ID_FAMILIA
 JOIN SYST.PARAMETRO_VALOR p ON p.ID_PARAMETRO_VALOR=f.ID_CATEGORIA_PARAM LEFT JOIN INV.UBICACION u ON u.ID_UBICACION=a.ID_UBICACION_ACTUAL
 LEFT JOIN SEC.USUARIO r ON r.ID_USUARIO=a.ID_RESPONSABLE JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=a.ESTADO_REGISTRO WHERE a.ID_ACTIVO=@op1_activo;
END;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de INV.sp_Kardex_ObtenerHistorialProducto; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnPuedeActivo(@usuario,@activo)=0 THROW 51003,N'Activo fuera de su alcance.',1;
 SELECT k.ID_KARDEX id,t.DESCRIPCION type,k.ORIGEN_HISTORICO origin,k.DESTINO_HISTORICO destination,
 e.DESCRIPCION status,k.FECHA_MOVIMIENTO date,u.NOMBRE executedBy,au.NOMBRE authorizedBy,k.OBSERVACIONES reason
 FROM INV.KARDEX_MOVIMIENTO k JOIN INV.TIPO_MOVIMIENTO t ON t.ID_TIPO_MOVIMIENTO=k.ID_TIPO_MOVIMIENTO
 JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=k.ID_ESTADO_EVENTO JOIN SEC.USUARIO u ON u.ID_USUARIO=k.ID_USUARIO_EJECUTA
 LEFT JOIN SEC.USUARIO au ON au.ID_USUARIO=k.ID_USUARIO_AUTORIZA
 WHERE k.ID_ACTIVO=@activo ORDER BY k.FECHA_MOVIMIENTO DESC,k.ID_KARDEX DESC;
END;
   RETURN;
  END
  ELSE IF @tipo=3
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de INV.sp_Especificaciones; conserva validación, alcance y transacción.
BEGIN SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnPuedeActivo(@usuario,@activo)=0 THROW 51003,N'Activo fuera de alcance.',1;
 SELECT e.ID_ESPECIFICACION id,e.NOMBRE name,s.VALOR_TEXTO value,e.UNIDAD unit FROM INV.ACTIVO_ESPECIFICACION s
 JOIN INV.ESPECIFICACION_TECNICA e ON e.ID_ESPECIFICACION=s.ID_ESPECIFICACION WHERE s.ID_ACTIVO=@activo;
END;
   RETURN;
  END
  ELSE IF @tipo=4
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de INV.sp_ActivoBuscar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 THROW 51003,N'Permiso insuficiente.',1;
 DECLARE @op4_id INT=TRY_CAST(@consulta AS INT),@op4_qr UNIQUEIDENTIFIER=TRY_CAST(@consulta AS UNIQUEIDENTIFIER),@op4_token UNIQUEIDENTIFIER;
 SELECT @op4_token=TOKEN_QR FROM INV.ACTIVO WHERE (ID_ACTIVO=@op4_id OR CODIGO_PATRIMONIAL=@consulta OR TOKEN_QR=@op4_qr)
 AND SEC.fnPuedeActivo(@usuario,ID_ACTIVO)=1;
 IF @op4_token IS NULL THROW 51004,N'No se encontró el activo dentro de su alcance.',1;
 EXEC INV.CON_ACTIVO @tipo=1,@usuario=@usuario,@token=@op4_token;
END;
   RETURN;
  END
  ELSE IF @tipo=5
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de INV.sp_ActivoEdicionObtener; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnTienePermiso(@usuario,302)=0 OR SEC.fnTienePermiso(@usuario,504)=0
  OR SEC.fnPuedeActivo(@usuario,@activo)=0 THROW 51003,N'No tienes acceso a la edición de este equipo.',1;
 SELECT a.ID_ACTIVO id,a.CODIGO_PATRIMONIAL code,a.TOKEN_QR token,a.ID_ITEM productId,
  COALESCE(a.NOMBRE_PRODUCTO,i.DESCRIPCION) name,i.MARCA brand,i.MODELO model,a.NUMERO_SERIE serial,
  i.ID_FAMILIA familyId,f.ID_CATEGORIA_PARAM categoryId,a.ID_UBICACION_ACTUAL locationId,
  a.ID_RESPONSABLE responsibleId,a.ESTADO_REGISTRO stateId,
  COALESCE(a.FECHA_ADQUISICION,o.FECHA) acquisitionDate,
  CONVERT(VARCHAR(16),CONVERT(VARBINARY(8),a.VERSION),2) expectedVersion,
  CONVERT(VARCHAR(16),CONVERT(VARBINARY(8),v.VERSION_EDICION),2) expectedValuationVersion,
  CAST(CASE WHEN v.ID_ACTIVO IS NULL THEN 0 ELSE 1 END AS BIT) valuationConfigured,
  v.ID_CATEGORIA accountingCategoryId,v.PRECIO unitPrice,v.RESIDUAL residualValue,
  v.DEPRECIABLE depreciable,v.VIDA_MESES usefulLifeMonths,v.FECHA_USO availableForUseDate
 FROM INV.ACTIVO a JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM
 JOIN INV.FAMILIA_PRODUCTO f ON f.ID_FAMILIA=i.ID_FAMILIA
 JOIN INV.OPERACION_DETALLE d ON d.ID_DETALLE=a.ID_DETALLE_INGRESO
 JOIN INV.OPERACION o ON o.ID_OPERACION=d.ID_OPERACION
 LEFT JOIN INV.ACTIVO_VALORACION v ON v.ID_ACTIVO=a.ID_ACTIVO
 WHERE a.ID_ACTIVO=@activo AND a.ESTADO_REGISTRO<>2 AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1
  AND SEC.fnTienePermiso(@usuario,301)=1 AND SEC.fnTienePermiso(@usuario,302)=1 AND SEC.fnTienePermiso(@usuario,504)=1;
END;
   RETURN;
  END
  ELSE IF @tipo=6
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de INV.sp_ActivoEdicionCampos; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,302)=0 OR SEC.fnTienePermiso(@usuario,504)=0
  THROW 51003,N'No tienes acceso a esta acción.',1;
 IF NOT EXISTS(SELECT 1 FROM INV.FAMILIA_PRODUCTO WHERE ID_FAMILIA=@familia AND ESTADO_REGISTRO=1)
  THROW 51002,N'Selecciona un tipo de equipo disponible.',1;
 SELECT e.ID_ESPECIFICACION id,e.NOMBRE name,e.TIPO_DATO dataType,e.UNIDAD unit,f.OBLIGATORIO required
 FROM INV.FAMILIA_ESPECIFICACION f JOIN INV.ESPECIFICACION_TECNICA e ON e.ID_ESPECIFICACION=f.ID_ESPECIFICACION
 WHERE f.ID_FAMILIA=@familia;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.CON_CATALOGO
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
   -- Implementación de INV.sp_Lookup; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM SEC.USUARIO WHERE ID_USUARIO=@usuario AND ESTADO_REGISTRO=1) THROW 51003,N'Cuenta inactiva.',1;
 IF @tipo=1 SELECT ID_PARAMETRO_VALOR id,VALOR_TEXTO name,ID_PARAMETRO_TIPO groupId FROM SYST.PARAMETRO_VALOR WHERE ESTADO_REGISTRO=1;
 IF @tipo=2 SELECT ID_FAMILIA id,NOMBRE name,ID_CATEGORIA_PARAM categoryId FROM INV.FAMILIA_PRODUCTO WHERE ESTADO_REGISTRO=1;
 IF @tipo=3 SELECT ID_UBICACION id,NOMBRE name,ID_UBICACION_PADRE parentId FROM INV.UBICACION WHERE ID_UBICACION IN(SELECT ID_UBICACION FROM SEC.fnUbicaciones(@usuario)) AND ESTADO_REGISTRO=1;
 IF @tipo=4 SELECT ID_USUARIO id,NOMBRE name FROM SEC.USUARIO WHERE ESTADO_REGISTRO=1;
 IF @tipo=5 AND (SEC.fnTienePermiso(@usuario,701)=1 OR SEC.fnTienePermiso(@usuario,402)=1 OR SEC.fnTienePermiso(@usuario,1301)=1 OR SEC.fnTienePermiso(@usuario,1402)=1) SELECT ID_TERCERO id,NOMBRE name,DOCUMENTO document FROM INV.TERCERO WHERE ESTADO_REGISTRO=1;
 IF @tipo=6 SELECT ID_ITEM id,DESCRIPCION name,ID_FAMILIA familyId,MARCA brand,MODELO model FROM INV.ITEM WHERE ESTADO_REGISTRO=1;
 IF @tipo=7 SELECT ID_TIPO_MOVIMIENTO id,DESCRIPCION name,MODO mode,REQUIERE_TERCERO institutionRequired FROM INV.TIPO_MOVIMIENTO WHERE ID_TIPO_MOVIMIENTO NOT IN(8,9) /* GUI_TIPOS_SOLICITABLES */;
 IF @tipo=8 SELECT CAST(NULL AS INT) id WHERE 1=0;
 IF @tipo=9 SELECT ID_ESPECIFICACION id,NOMBRE name,TIPO_DATO dataType,UNIDAD unit FROM INV.ESPECIFICACION_TECNICA;
 IF @tipo=10 SELECT ID_CATEGORIA categoryId,ID_ESPECIFICACION specificationId,OBLIGATORIO required FROM INV.CATEGORIA_ESPECIFICACION;
 IF @tipo=11 AND SEC.fnTienePermiso(@usuario,1001)=1 SELECT ID_PERMISO id,MODULO module,ACCION name FROM SEC.PERMISO;
 IF @tipo=12 AND SEC.fnTienePermiso(@usuario,901)=1 SELECT ID_ROL id,NOMBRE name FROM SEC.ROL WHERE ESTADO_REGISTRO=1;
 IF @tipo=13 SELECT ID_FAMILIA familyId,ID_ESPECIFICACION specificationId,OBLIGATORIO required FROM INV.FAMILIA_ESPECIFICACION;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.CON_CONFIGURACION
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
   -- Implementación de INV.sp_ConfiguracionGrupos; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,1101)=0 THROW 51003,N'No tienes acceso a Configuración.',1;
 SELECT ID_PARAMETRO_TIPO id,CODIGO_GRUPO code,NOMBRE_GRUPO name
 FROM SYST.PARAMETRO_TIPO WHERE SEC.fnTienePermiso(@usuario,1101)=1
 ORDER BY ID_PARAMETRO_TIPO;
END;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de INV.sp_ConfiguracionListar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,1101)=0 THROW 51003,N'No tienes acceso a Configuración.',1;
 IF @offset<0 OR @offset>1000000 OR @take<1 OR @take>11 THROW 51002,N'Paginación inválida.',1;
 IF @codigoGrupo IS NOT NULL AND NOT EXISTS(SELECT 1 FROM SYST.PARAMETRO_TIPO WHERE CODIGO_GRUPO=@codigoGrupo)
  THROW 51002,N'Selecciona un grupo disponible.',1;
 -- La relación es la FK ID_PARAMETRO_TIPO. Nunca se interpreta el prefijo del ID del valor.
 SELECT p.ID_PARAMETRO_VALOR id,p.VALOR_TEXTO name,t.NOMBRE_GRUPO family,
  p.ID_PARAMETRO_TIPO groupId,t.CODIGO_GRUPO groupCode,p.VALOR_CODIGO code,e.DESCRIPCION status
 FROM SYST.PARAMETRO_VALOR p
 JOIN SYST.PARAMETRO_TIPO t ON t.ID_PARAMETRO_TIPO=p.ID_PARAMETRO_TIPO
 JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=p.ESTADO_REGISTRO
 WHERE (@codigoGrupo IS NULL OR t.CODIGO_GRUPO=@codigoGrupo) AND SEC.fnTienePermiso(@usuario,1101)=1
 ORDER BY p.ID_PARAMETRO_VALOR OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.CON_DEPRECIACION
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
   -- Implementación de INV.sp_PoliticasDepreciacion; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 AND SEC.fnTienePermiso(@usuario,1101)=0
  THROW 51003,N'Permiso insuficiente.',1;
 SELECT ID_CATEGORIA categoryId,NOMBRE name,CUENTA accountCode,DEPRECIABLE depreciable,
  VIDA_MESES usefulLifeMonths,RESIDUAL_PORCENTAJE residualPercent,REVISION expectedVersion,MOTIVO reason,
  CASE WHEN DEPRECIABLE=1 THEN CAST(1200.0/VIDA_MESES AS DECIMAL(10,4)) ELSE 0 END annualRate
 FROM INV.POLITICA_DEPRECIACION ORDER BY CUENTA;
END;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de INV.sp_ValoracionObtener; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnPuedeActivo(@usuario,@activo)=0
  THROW 51003,N'Activo inexistente o fuera de su alcance.',1;
 SELECT v.ID_CATEGORIA accountingCategoryId,v.CATEGORIA accountingCategory,v.CUENTA accountCode,
  v.REVISION policyVersion,v.PRECIO unitPrice,v.RESIDUAL residualValue,v.DEPRECIABLE depreciable,
  v.VIDA_MESES usefulLifeMonths,v.FECHA_USO availableForUseDate,'PEN' currency,
  (SELECT COALESCE(a.FECHA_ADQUISICION,o.FECHA) FROM INV.ACTIVO a JOIN INV.OPERACION_DETALLE d ON d.ID_DETALLE=a.ID_DETALLE_INGRESO
   JOIN INV.OPERACION o ON o.ID_OPERACION=d.ID_OPERACION WHERE a.ID_ACTIVO=v.ID_ACTIVO) acquisitionDate,
  (SELECT MIN(CONVERT(DATE,e.FECHA)) FROM INV.MOVIMIENTO m JOIN INV.EGRESO e ON e.ID_EGRESO=m.ID_EGRESO WHERE m.ID_ACTIVO=v.ID_ACTIVO) disposalDate
 FROM INV.ACTIVO_VALORACION v WHERE v.ID_ACTIVO=@activo AND SEC.fnTienePermiso(@usuario,301)=1 AND SEC.fnPuedeActivo(@usuario,v.ID_ACTIVO)=1;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.CON_EGRESO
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
   -- Implementación de INV.sp_Egresos; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,1501)=0 THROW 51003,N'Permiso insuficiente.',1;
 IF @offset<0 OR @take<1 OR @take>101 THROW 51002,N'Paginación inválida.',1;
 -- Una cabecera solo es visible si todas sus unidades están dentro del alcance.
 DECLARE @local_visibles TABLE(ID BIGINT PRIMARY KEY);
 INSERT @local_visibles SELECT e.ID_EGRESO FROM INV.EGRESO e WHERE
 EXISTS(SELECT 1 FROM INV.MOVIMIENTO m WHERE m.ID_EGRESO=e.ID_EGRESO AND m.ESTADO_REGISTRO=203)
 AND NOT EXISTS(SELECT 1 FROM INV.MOVIMIENTO m WHERE m.ID_EGRESO=e.ID_EGRESO AND SEC.fnPuedeMovimientoEgreso(@usuario,m.ID_MOVIMIENTO)=0);
 IF @tipo=1
 BEGIN
  SELECT e.ID_EGRESO id,e.CODIGO code,CONVERT(VARCHAR(10),e.FECHA,23) date,t.DESCRIPCION type,COALESCE(p.NOMBRE,(SELECT TOP(1) m.MOTIVO FROM INV.MOVIMIENTO m WHERE m.ID_EGRESO=e.ID_EGRESO ORDER BY m.ID_MOVIMIENTO),N'Baja definitiva') institution,
  (SELECT COUNT(*) FROM INV.MOVIMIENTO m WHERE m.ID_EGRESO=e.ID_EGRESO AND m.ESTADO_REGISTRO=203) quantity,
  (SELECT COUNT(*) FROM (SELECT d.ID_DOCUMENTO FROM DOC.EGRESO_DOCUMENTO d WHERE d.ID_EGRESO=e.ID_EGRESO
   UNION SELECT d.ID_DOCUMENTO FROM DOC.MOVIMIENTO_DOCUMENTO d JOIN INV.MOVIMIENTO m ON m.ID_MOVIMIENTO=d.ID_MOVIMIENTO WHERE m.ID_EGRESO=e.ID_EGRESO) x) documents,
  e.ID_TIPO_MOVIMIENTO typeId,
  CASE WHEN e.CLAVE_LOTE IS NOT NULL AND EXISTS(SELECT 1 FROM INV.MOVIMIENTO m WHERE m.CLAVE_LOTE=e.CLAVE_LOTE AND m.ESTADO_REGISTRO<>203)
  THEN N'Confirmación parcial' ELSE N'Confirmado' END status
  FROM INV.EGRESO e JOIN @local_visibles v ON v.ID=e.ID_EGRESO
  JOIN INV.TIPO_MOVIMIENTO t ON t.ID_TIPO_MOVIMIENTO=e.ID_TIPO_MOVIMIENTO
  LEFT JOIN INV.TERCERO p ON p.ID_TERCERO=e.ID_TERCERO
  ORDER BY e.ID_EGRESO DESC OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
  RETURN;
 END;
 IF NOT EXISTS(SELECT 1 FROM @local_visibles WHERE ID=@id) THROW 51003,N'Egreso inexistente o fuera de alcance.',1;
 IF @tipo=2
 SELECT m.ID_ACTIVO id,m.ID_MOVIMIENTO movementId,a.CODIGO_PATRIMONIAL code,COALESCE(a.NOMBRE_PRODUCTO,i.DESCRIPCION) name,
 a.NUMERO_SERIE serial,k.ORIGEN_HISTORICO origin,m.MOTIVO reason,CONVERT(VARCHAR(23),k.FECHA_MOVIMIENTO,126)+'Z' date,
 u.NOMBRE authorizedBy,x.NOMBRE confirmedBy,s.DESCRIPCION status
 FROM INV.MOVIMIENTO m JOIN INV.ACTIVO a ON a.ID_ACTIVO=m.ID_ACTIVO
 JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM
 JOIN INV.KARDEX_MOVIMIENTO k ON k.ID_MOVIMIENTO=m.ID_MOVIMIENTO AND k.ID_ESTADO_EVENTO=203
 JOIN SYST.ESTADO_REGISTROS s ON s.ESTADO_REGISTRO=a.ESTADO_REGISTRO
 LEFT JOIN SEC.USUARIO u ON u.ID_USUARIO=m.ID_USUARIO_AUTORIZA
 LEFT JOIN SEC.USUARIO x ON x.ID_USUARIO=m.ID_USUARIO_RECIBE
 WHERE m.ID_EGRESO=@id AND m.ESTADO_REGISTRO=203 ORDER BY a.ID_ACTIVO;
 ELSE IF @tipo=3
 SELECT d.ID_DOCUMENTO id,d.NUMERO number,p.VALOR_TEXTO type,d.FECHA date
 FROM DOC.DOCUMENTO d JOIN SYST.PARAMETRO_VALOR p ON p.ID_PARAMETRO_VALOR=d.ID_TIPO_DOCUMENTO
 WHERE d.ID_DOCUMENTO IN(SELECT ID_DOCUMENTO FROM DOC.EGRESO_DOCUMENTO WHERE ID_EGRESO=@id
 UNION SELECT md.ID_DOCUMENTO FROM DOC.MOVIMIENTO_DOCUMENTO md JOIN INV.MOVIMIENTO m ON m.ID_MOVIMIENTO=md.ID_MOVIMIENTO WHERE m.ID_EGRESO=@id)
 ORDER BY d.ID_DOCUMENTO;
 ELSE THROW 51002,N'Vista de egreso inválida.',1;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.CON_INGRESO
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
   -- Implementación de INV.sp_IngresoDetalle; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,1401)=0 THROW 51003,N'Permiso insuficiente.',1;
 IF NOT EXISTS(SELECT 1 FROM INV.OPERACION o WHERE o.ID_OPERACION=@id AND (o.ID_USUARIO=@usuario OR EXISTS(SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@usuario AND ID_UBICACION IS NULL)
 OR EXISTS(SELECT 1 FROM INV.OPERACION_DETALLE d JOIN INV.ACTIVO a ON a.ID_DETALLE_INGRESO=d.ID_DETALLE
 WHERE d.ID_OPERACION=o.ID_OPERACION AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1)))
  THROW 51003,N'Ingreso inexistente o fuera de alcance.',1;
 IF @tipo=1
 SELECT d.ID_DETALLE id,i.DESCRIPCION name,d.CANTIDAD quantity,d.VALOR_UNITARIO unitPrice,
 (SELECT COUNT(*) FROM INV.ACTIVO a WHERE a.ID_DETALLE_INGRESO=d.ID_DETALLE) registered
 FROM INV.OPERACION_DETALLE d JOIN INV.ITEM i ON i.ID_ITEM=d.ID_ITEM WHERE d.ID_OPERACION=@id ORDER BY d.ID_DETALLE;
 ELSE IF @tipo=2
 SELECT doc.ID_DOCUMENTO id,doc.NUMERO number,p.VALOR_TEXTO type,doc.FECHA date
 FROM DOC.OPERACION_DOCUMENTO od JOIN DOC.DOCUMENTO doc ON doc.ID_DOCUMENTO=od.ID_DOCUMENTO
 JOIN SYST.PARAMETRO_VALOR p ON p.ID_PARAMETRO_VALOR=doc.ID_TIPO_DOCUMENTO WHERE od.ID_OPERACION=@id ORDER BY doc.ID_DOCUMENTO;
 ELSE IF @tipo=3
 -- GUI_INGRESO_UNIDADES: detalle individual, sin modificar códigos ni QR.
 SELECT a.ID_ACTIVO id,a.CODIGO_PATRIMONIAL code,a.TOKEN_QR token,
  COALESCE(a.NOMBRE_PRODUCTO,i.DESCRIPCION) name,i.MARCA brand,i.MODELO model,
  a.NUMERO_SERIE serial,a.ESTADO_REGISTRO stateId,e.DESCRIPCION status,
  INV.fnRutaUbicacion(a.ID_UBICACION_ACTUAL) location,INV.fnBloqueoAnulacionActivo(a.ID_ACTIVO) blockReason
 FROM INV.ACTIVO a JOIN INV.OPERACION_DETALLE d ON d.ID_DETALLE=a.ID_DETALLE_INGRESO
 JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM
 JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=a.ESTADO_REGISTRO
 WHERE d.ID_OPERACION=@id AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1
 ORDER BY a.ID_ACTIVO;
 ELSE THROW 51002,N'Vista de ingreso inválida.',1;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.CON_LISTADO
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
   -- Implementación de INV.sp_Listar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,@tipo*10+1)=0 THROW 51003,N'No tiene permiso para consultar este módulo.',1;
 IF @tipo=10
 SELECT (SELECT COUNT(*) FROM INV.ACTIVO a WHERE a.ESTADO_REGISTRO<>2 AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1) assets,
 /* GUI_DASHBOARD_SOLICITUDES */ (SELECT COUNT(*) FROM INV.MOVIMIENTO m WHERE SEC.fnPuedeActivo(@usuario,m.ID_ACTIVO)=1 AND m.FECHA>=DATEFROMPARTS(YEAR(SYSUTCDATETIME()),MONTH(SYSUTCDATETIME()),1) AND m.FECHA<DATEADD(MONTH,1,DATEFROMPARTS(YEAR(SYSUTCDATETIME()),MONTH(SYSUTCDATETIME()),1))) movements,
 (SELECT COUNT(*) FROM INV.ACTIVO a WHERE a.ESTADO_REGISTRO<>2 AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1 AND a.ESTADO_REGISTRO=11) maintenance,
 (SELECT COUNT(*) FROM INV.MOVIMIENTO m WHERE SEC.fnPuedeActivo(@usuario,m.ID_ACTIVO)=1 AND m.ESTADO_REGISTRO=201) pending;
 IF @tipo=30
 SELECT a.ID_ACTIVO id,a.ID_ITEM productId,(SELECT TOP(1) fp.ID_FOTO FROM DOC.FOTO_PRODUCTO fp WHERE fp.ID_ITEM=a.ID_ITEM AND fp.ESTADO_REGISTRO=1 ORDER BY fp.PRINCIPAL DESC,fp.FECHA,fp.ID_FOTO) photoId,/* GUI_FOTO_PROYECCION */a.CODIGO_PATRIMONIAL code,a.TOKEN_QR token,COALESCE(a.NOMBRE_PRODUCTO,i.DESCRIPCION) name,i.MARCA brand,i.MODELO model,
 f.NOMBRE family,p.VALOR_TEXTO category,a.NUMERO_SERIE serial,u.NOMBRE location,a.ID_UBICACION_ACTUAL locationId,
 r.NOMBRE responsible,a.ESTADO_REGISTRO stateId,e.DESCRIPCION status,
 (SELECT TOP(1) em.DESCRIPCION FROM INV.MOVIMIENTO m JOIN SYST.ESTADO_REGISTROS em ON em.ESTADO_REGISTRO=m.ESTADO_REGISTRO
 WHERE m.ID_ACTIVO=a.ID_ACTIVO AND m.ESTADO_REGISTRO IN(201,202,204) ORDER BY m.ID_MOVIMIENTO DESC) movementStatus
 FROM INV.ACTIVO a JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM JOIN INV.FAMILIA_PRODUCTO f ON f.ID_FAMILIA=i.ID_FAMILIA
 JOIN SYST.PARAMETRO_VALOR p ON p.ID_PARAMETRO_VALOR=f.ID_CATEGORIA_PARAM
 LEFT JOIN INV.UBICACION u ON u.ID_UBICACION=a.ID_UBICACION_ACTUAL LEFT JOIN SEC.USUARIO r ON r.ID_USUARIO=a.ID_RESPONSABLE
 JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=a.ESTADO_REGISTRO WHERE a.ESTADO_REGISTRO<>2 AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1
 ORDER BY a.ID_ACTIVO DESC OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
 IF @tipo=40
 SELECT m.ID_MOVIMIENTO id,CAST(CASE WHEN m.ID_TIPO_MOVIMIENTO IN(4,7) THEN 1 ELSE 0 END AS BIT) definitive,m.ID_ACTIVO assetId,a.CODIGO_PATRIMONIAL code,COALESCE(a.NOMBRE_PRODUCTO,i.DESCRIPCION) name,t.DESCRIPCION type,
 o.NOMBRE origin,d.NOMBRE destination,te.NOMBRE institution,s.NOMBRE requestedBy,e.DESCRIPCION status,m.ESTADO_REGISTRO stateId,
 m.FECHA date,m.MOTIVO reason
 FROM INV.MOVIMIENTO m JOIN INV.ACTIVO a ON a.ID_ACTIVO=m.ID_ACTIVO JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM
 JOIN INV.TIPO_MOVIMIENTO t ON t.ID_TIPO_MOVIMIENTO=m.ID_TIPO_MOVIMIENTO
 LEFT JOIN INV.UBICACION o ON o.ID_UBICACION=m.ID_UBICACION_ORIGEN LEFT JOIN INV.UBICACION d ON d.ID_UBICACION=m.ID_UBICACION_DESTINO
 LEFT JOIN INV.TERCERO te ON te.ID_TERCERO=m.ID_TERCERO JOIN SEC.USUARIO s ON s.ID_USUARIO=m.ID_USUARIO_SOLICITA
 JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=m.ESTADO_REGISTRO
 WHERE SEC.fnPuedeActivo(@usuario,m.ID_ACTIVO)=1
 ORDER BY m.ID_MOVIMIENTO DESC OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
 IF @tipo=50
 SELECT u.ID_UBICACION id,u.CODIGO code,u.NOMBRE name,u.ID_UBICACION_PADRE parentId,p.NOMBRE parent,u.ESTADO_REGISTRO stateId,
 u.ID_TIPO_ESPACIO_PARAM typeId,t.VALOR_TEXTO type,u.ID_RESPONSABLE responsibleId,r.NOMBRE responsible,
 (SELECT COUNT(*) FROM INV.ACTIVO a WHERE a.ID_UBICACION_ACTUAL=u.ID_UBICACION AND a.ESTADO_REGISTRO<>2) quantity,e.DESCRIPCION status
 FROM INV.UBICACION u LEFT JOIN INV.UBICACION p ON p.ID_UBICACION=u.ID_UBICACION_PADRE
 JOIN SYST.PARAMETRO_VALOR t ON t.ID_PARAMETRO_VALOR=u.ID_TIPO_ESPACIO_PARAM
 LEFT JOIN SEC.USUARIO r ON r.ID_USUARIO=u.ID_RESPONSABLE JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=u.ESTADO_REGISTRO
 WHERE u.ID_UBICACION IN(SELECT ID_UBICACION FROM SEC.fnUbicaciones(@usuario))
 ORDER BY u.ID_UBICACION OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
 IF @tipo=60
 SELECT m.ID_MANTENIMIENTO id,a.CODIGO_PATRIMONIAL code,COALESCE(a.NOMBRE_PRODUCTO,i.DESCRIPCION) name,m.FECHA_PROGRAMADA date,
 m.DESCRIPCION description,u.NOMBRE technician,e.DESCRIPCION status,m.ESTADO_REGISTRO stateId
 FROM INV.MANTENIMIENTO m JOIN INV.ACTIVO a ON a.ID_ACTIVO=m.ID_ACTIVO JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM
 JOIN SEC.USUARIO u ON u.ID_USUARIO=m.ID_TECNICO JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=m.ESTADO_REGISTRO
 WHERE a.ESTADO_REGISTRO<>2 AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1 ORDER BY m.FECHA_PROGRAMADA,m.ID_MANTENIMIENTO
 OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
 IF @tipo=70
 SELECT d.ID_DOCUMENTO id,d.NUMERO number,p.VALOR_TEXTO type,t.NOMBRE institution,d.ID_TERCERO institutionId,d.FECHA date,d.MONTO amount,
 (SELECT COUNT(*) FROM DOC.ADJUNTO a WHERE a.ID_DOCUMENTO=d.ID_DOCUMENTO) files
 FROM DOC.DOCUMENTO d JOIN SYST.PARAMETRO_VALOR p ON p.ID_PARAMETRO_VALOR=d.ID_TIPO_DOCUMENTO
 JOIN INV.TERCERO t ON t.ID_TERCERO=d.ID_TERCERO
 WHERE EXISTS(SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@usuario AND ID_UBICACION IS NULL)
 OR d.ID_USUARIO=@usuario
 OR EXISTS(SELECT 1 FROM DOC.OPERACION_DOCUMENTO od JOIN INV.OPERACION_DETALLE odt ON odt.ID_OPERACION=od.ID_OPERACION
 JOIN INV.ACTIVO a ON a.ID_DETALLE_INGRESO=odt.ID_DETALLE WHERE od.ID_DOCUMENTO=d.ID_DOCUMENTO AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1)
 ORDER BY d.ID_DOCUMENTO DESC OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
 IF @tipo=80
 SELECT u.ID_UBICACION id,COALESCE(u.NOMBRE,N'Fuera de la institución') location,f.NOMBRE family,
 e.DESCRIPCION status,COUNT(*) quantity
 FROM INV.ACTIVO a JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM JOIN INV.FAMILIA_PRODUCTO f ON f.ID_FAMILIA=i.ID_FAMILIA
 LEFT JOIN INV.UBICACION u ON u.ID_UBICACION=a.ID_UBICACION_ACTUAL JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=a.ESTADO_REGISTRO
 WHERE a.ESTADO_REGISTRO<>2 AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1 GROUP BY u.ID_UBICACION,u.NOMBRE,f.NOMBRE,e.DESCRIPCION
 ORDER BY u.ID_UBICACION,f.NOMBRE OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
 IF @tipo=90
 SELECT u.ID_USUARIO id,u.NOMBRE name,u.USERNAME username,u.CORREO email,e.DESCRIPCION status,u.ESTADO_REGISTRO stateId,
 STUFF((SELECT N', '+r.NOMBRE FROM SEC.ROL r JOIN SEC.USUARIO_ROL ur ON ur.ID_ROL=r.ID_ROL WHERE ur.ID_USUARIO=u.ID_USUARIO ORDER BY r.ID_ROL FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,2,N'') roles
 FROM SEC.USUARIO u JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=u.ESTADO_REGISTRO
 ORDER BY u.ID_USUARIO OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
 IF @tipo=100
 SELECT r.ID_ROL id,r.NOMBRE name,e.DESCRIPCION status,
 (SELECT COUNT(*) FROM SEC.ROL_PERMISO rp WHERE rp.ID_ROL=r.ID_ROL) permissions
 FROM SEC.ROL r JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=r.ESTADO_REGISTRO
 ORDER BY r.ID_ROL OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
 IF @tipo=110
 SELECT p.ID_PARAMETRO_VALOR id,p.VALOR_TEXTO name,t.NOMBRE_GRUPO family,p.ID_PARAMETRO_TIPO groupId,
 p.VALOR_CODIGO code,e.DESCRIPCION status FROM SYST.PARAMETRO_VALOR p
 JOIN SYST.PARAMETRO_TIPO t ON t.ID_PARAMETRO_TIPO=p.ID_PARAMETRO_TIPO
 JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=p.ESTADO_REGISTRO
 ORDER BY p.ID_PARAMETRO_VALOR OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
 IF @tipo=120
 SELECT a.ID_EVENTO id,u.NOMBRE name,a.MODULO moduleId,a.ACCION actionId,a.ID_REGISTRO recordId,a.FECHA date,a.DETALLE detail
 FROM AUD.EVENTO a JOIN SEC.USUARIO u ON u.ID_USUARIO=a.ID_USUARIO
 ORDER BY a.ID_EVENTO DESC OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
 IF @tipo=130
 SELECT t.ID_TERCERO id,t.NOMBRE name,t.DOCUMENTO document,t.CONTACTO contact,t.CORREO email,t.TELEFONO phone,t.DIRECCION address,
 t.ESTADO_REGISTRO stateId,e.DESCRIPCION status
 FROM INV.TERCERO t JOIN SYST.ESTADO_REGISTROS e ON e.ESTADO_REGISTRO=t.ESTADO_REGISTRO
 /* GUI_LISTA_PROVEEDORES_VIGENTES */ WHERE t.ESTADO_REGISTRO<>2 ORDER BY t.NOMBRE,t.ID_TERCERO OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;
 IF @tipo=140
 SELECT o.ID_OPERACION id,o.CODIGO_INGRESO code,o.FECHA date,t.DESCRIPCION type,o.ID_TIPO_MOVIMIENTO typeId,o.ESTADO_REGISTRO stateId,
 p.NOMBRE institution,o.ID_TERCERO institutionId,o.OBSERVACIONES reason,u.NOMBRE registeredBy,
 (SELECT SUM(d.CANTIDAD) FROM INV.OPERACION_DETALLE d WHERE d.ID_OPERACION=o.ID_OPERACION) quantity,
 (SELECT SUM(d.CANTIDAD*d.VALOR_UNITARIO) FROM INV.OPERACION_DETALLE d WHERE d.ID_OPERACION=o.ID_OPERACION) amount,
 (SELECT COUNT(*) FROM DOC.OPERACION_DOCUMENTO doc WHERE doc.ID_OPERACION=o.ID_OPERACION) documents
 FROM INV.OPERACION o JOIN INV.TIPO_MOVIMIENTO t ON t.ID_TIPO_MOVIMIENTO=o.ID_TIPO_MOVIMIENTO
 JOIN INV.TERCERO p ON p.ID_TERCERO=o.ID_TERCERO JOIN SEC.USUARIO u ON u.ID_USUARIO=o.ID_USUARIO
 /* GUI_EXCLUIR_ANULADOS */ WHERE o.ESTADO_REGISTRO<>2 AND (o.ID_USUARIO=@usuario OR EXISTS(SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@usuario AND ID_UBICACION IS NULL)
 OR EXISTS(SELECT 1 FROM INV.OPERACION_DETALLE d JOIN INV.ACTIVO a ON a.ID_DETALLE_INGRESO=d.ID_DETALLE
 WHERE d.ID_OPERACION=o.ID_OPERACION AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1))
 ORDER BY o.ID_OPERACION DESC OFFSET @offset ROWS FETCH NEXT @take ROWS ONLY;

END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.CON_PROVEEDOR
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
   -- Implementación de INV.sp_ProveedorPorDocumento; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,1301)=0 AND SEC.fnTienePermiso(@usuario,1402)=0
  THROW 51003,N'No tiene permiso para consultar proveedores.',1;
 IF NULLIF(LTRIM(RTRIM(@documento)),N'') IS NULL
  THROW 51002,N'RUC / identificación inválido.',1;
 -- Se incluyen los inactivos para impedir que la pantalla sugiera duplicarlos.
 SELECT ID_TERCERO id,NOMBRE name,DOCUMENTO document,CONTACTO contact,CORREO email,
  TELEFONO phone,DIRECCION address,ESTADO_REGISTRO stateId
 FROM INV.TERCERO WHERE DOCUMENTO=LTRIM(RTRIM(@documento));
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.CON_RESUMEN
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
   -- Implementación de INV.sp_Dashboard; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,101)=0 THROW 51003,N'Permiso insuficiente.',1;
 IF @tipo=1
 BEGIN
  DECLARE @local_mes DATE=DATEFROMPARTS(YEAR(SYSUTCDATETIME()),MONTH(SYSUTCDATETIME()),1);
  WITH meses AS(SELECT DATEADD(MONTH,-5,@local_mes) fecha UNION ALL SELECT DATEADD(MONTH,1,fecha) FROM meses WHERE fecha<@local_mes)
  SELECT CONVERT(CHAR(7),m.fecha,126) label,COUNT(k.ID_KARDEX) count
  FROM meses m LEFT JOIN INV.KARDEX_MOVIMIENTO k ON k.FECHA_MOVIMIENTO>=m.fecha AND k.FECHA_MOVIMIENTO<DATEADD(MONTH,1,m.fecha)
   AND SEC.fnPuedeActivo(@usuario,k.ID_ACTIVO)=1 GROUP BY m.fecha ORDER BY m.fecha;
 END;
 IF @tipo=2 SELECT f.NOMBRE name,COUNT(*) count FROM INV.ACTIVO a JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM
 JOIN INV.FAMILIA_PRODUCTO f ON f.ID_FAMILIA=i.ID_FAMILIA WHERE a.ESTADO_REGISTRO<>2 AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1
 GROUP BY f.ID_FAMILIA,f.NOMBRE ORDER BY count DESC;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.CON_SERVICIO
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
   -- Implementación de INV.sp_ContextoServicio; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF @tipo=1
 BEGIN
  IF SEC.fnTienePermiso(@usuario,302)=0 THROW 51003,N'No puede registrar activos.',1;
  SELECT d.ID_DETALLE id,d.CANTIDAD quantity,
   (SELECT COUNT(*) FROM INV.ACTIVO a WHERE a.ID_DETALLE_INGRESO=d.ID_DETALLE) registered
  FROM INV.OPERACION_DETALLE d JOIN INV.OPERACION o ON o.ID_OPERACION=d.ID_OPERACION
  WHERE d.ID_DETALLE=@id AND (o.ID_USUARIO=@usuario OR EXISTS
   (SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@usuario AND ID_UBICACION IS NULL));
  IF @@ROWCOUNT=0 THROW 51003,N'Detalle de ingreso inexistente o fuera de alcance.',1;
 END
 ELSE IF @tipo=2
 BEGIN
  IF SEC.fnTienePermiso(@usuario,402)=0 OR SEC.fnPuedeActivo(@usuario,TRY_CAST(@id AS INT))=0
   THROW 51003,N'Activo fuera de alcance.',1;
  SELECT ID_ACTIVO id,ESTADO_REGISTRO stateId,ID_UBICACION_ACTUAL locationId
  FROM INV.ACTIVO WHERE ID_ACTIVO=@id;
 END
 ELSE IF @tipo=3
 BEGIN
  IF SEC.fnTienePermiso(@usuario,403)=0 AND SEC.fnTienePermiso(@usuario,404)=0 AND SEC.fnTienePermiso(@usuario,405)=0
   THROW 51003,N'No puede avanzar movimientos.',1;
  SELECT m.ESTADO_REGISTRO stateId FROM INV.MOVIMIENTO m
  WHERE m.ID_MOVIMIENTO=@id AND SEC.fnPuedeActivo(@usuario,m.ID_ACTIVO)=1;
  IF @@ROWCOUNT=0 THROW 51003,N'Movimiento inexistente o fuera de alcance.',1;
 END
 ELSE IF @tipo=4
 BEGIN
  IF SEC.fnTienePermiso(@usuario,402)=0 THROW 51003,N'No puede solicitar movimientos.',1;
  SELECT ID_MOVIMIENTO id,ID_ACTIVO assetId,ID_TIPO_MOVIMIENTO typeId,
   ID_UBICACION_DESTINO locationId,ID_TERCERO institutionId,MOTIVO reason
  FROM INV.MOVIMIENTO WHERE CLAVE_IDEMPOTENCIA=@clave AND ID_USUARIO_SOLICITA=@usuario
   AND SEC.fnPuedeActivo(@usuario,ID_ACTIVO)=1;
 END
 ELSE THROW 51002,N'Consulta de contexto inválida.',1;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.SQL_ACTIVO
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
   -- Implementación de INV.sp_ActivoEditar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnTienePermiso(@usuario,302)=0 OR SEC.fnTienePermiso(@usuario,504)=0
  THROW 51003,N'No tienes acceso a la edición de equipos.',1;
 DECLARE @op2_clave UNIQUEIDENTIFIER=TRY_CAST(@datos.value('(/request/editKey/text())[1]','nvarchar(50)') AS UNIQUEIDENTIFIER),
  @op2_versionTexto VARCHAR(20)=@datos.value('(/request/expectedVersion/text())[1]','varchar(20)'),
  @op2_valorVersionTexto VARCHAR(20)=NULLIF(@datos.value('(/request/expectedValuationVersion/text())[1]','varchar(20)'),''),
  @op2_nombre NVARCHAR(200)=LTRIM(RTRIM(@datos.value('(/request/name/text())[1]','nvarchar(200)'))),
  @op2_marca NVARCHAR(80)=NULLIF(LTRIM(RTRIM(@datos.value('(/request/brand/text())[1]','nvarchar(80)'))),N''),
  @op2_modelo NVARCHAR(80)=NULLIF(LTRIM(RTRIM(@datos.value('(/request/model/text())[1]','nvarchar(80)'))),N''),
  @op2_serie NVARCHAR(100)=NULLIF(LTRIM(RTRIM(@datos.value('(/request/serial/text())[1]','nvarchar(100)'))),N''),
  @op2_familia INT=TRY_CAST(@datos.value('(/request/familyId/text())[1]','nvarchar(20)') AS INT),
  @op2_ubicacion INT=TRY_CAST(NULLIF(@datos.value('(/request/locationId/text())[1]','nvarchar(20)'),N'') AS INT),
  @op2_responsable INT=TRY_CAST(NULLIF(@datos.value('(/request/responsibleId/text())[1]','nvarchar(20)'),N'') AS INT),
  @op2_estado INT=TRY_CAST(@datos.value('(/request/stateId/text())[1]','nvarchar(20)') AS INT),
  @op2_adquisicion DATE=TRY_CAST(@datos.value('(/request/acquisitionDate/text())[1]','nvarchar(30)') AS DATE),
  @op2_motivo NVARCHAR(500)=LTRIM(RTRIM(@datos.value('(/request/reason/text())[1]','nvarchar(500)'))),
  @op2_version VARBINARY(8),@op2_versionValor VARBINARY(8),@op2_actual VARBINARY(8),@op2_actualValor VARBINARY(8),
  @op2_producto INT,@op2_productoAnterior INT,@op2_familiaAnterior INT,@op2_marcaAnterior NVARCHAR(80),@op2_modeloAnterior NVARCHAR(80),
  @op2_serieAnterior NVARCHAR(200),@op2_ubicacionAnterior INT,@op2_estadoAnterior INT,
  @op2_antes XML,@op2_despues XML,@op2_lock INT,@op2_recurso NVARCHAR(255);
 SET @op2_version=TRY_CONVERT(VARBINARY(8),@op2_versionTexto,2);
 SET @op2_versionValor=TRY_CONVERT(VARBINARY(8),@op2_valorVersionTexto,2);
 IF @op2_clave IS NULL OR LEN(@op2_versionTexto)<>16 OR @op2_version IS NULL
  OR (@op2_valorVersionTexto IS NOT NULL AND (LEN(@op2_valorVersionTexto)<>16 OR @op2_versionValor IS NULL))
  OR NULLIF(@op2_nombre,N'') IS NULL OR NULLIF(@op2_motivo,N'') IS NULL OR @op2_familia IS NULL
  OR @op2_estado IS NULL OR @op2_adquisicion IS NULL OR @datos.exist('/request/specifications')=0
  THROW 51002,N'Completa los datos del equipo y el motivo del cambio.',1;
 -- El código y el QR nunca se aceptan como datos editables, ni siquiera desde un cliente modificado.
 IF @datos.exist('/request/code')=1 OR @datos.exist('/request/token')=1 OR @datos.exist('/request/id')=1
  THROW 51002,N'El código patrimonial y la identidad del equipo se conservan.',1;
 DECLARE @op2_spec TABLE(id INT NOT NULL PRIMARY KEY,valor NVARCHAR(500) NOT NULL);
 IF EXISTS(SELECT id FROM (SELECT n.value('(id/text())[1]','int') id FROM @datos.nodes('/request/specifications/item') x(n)) specs
  GROUP BY id HAVING COUNT(*)>1)
  THROW 51002,N'No repitas características.',1;
 INSERT @op2_spec SELECT n.value('(id/text())[1]','int'),LTRIM(RTRIM(n.value('(value/text())[1]','nvarchar(500)')))
 FROM @datos.nodes('/request/specifications/item') x(n);
 IF EXISTS(SELECT 1 FROM @op2_spec WHERE valor=N'') THROW 51002,N'Completa las características indicadas.',1;
 BEGIN TRY
  BEGIN TRAN;
  -- Las altas/revocaciones de seguridad usan el mismo recurso con bloqueo exclusivo.
  EXEC @op2_lock=sys.sp_getapplock @Resource=N'GUI_SEGURIDAD',@LockMode='Shared',@LockOwner='Transaction',@LockTimeout=10000;
  IF @op2_lock<0 THROW 51009,N'Los permisos se están actualizando. Inténtalo de nuevo.',1;
  IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnTienePermiso(@usuario,302)=0 OR SEC.fnTienePermiso(@usuario,504)=0
   THROW 51003,N'No tienes acceso a la edición de equipos.',1;
  SET @op2_recurso=N'ACTIVO_EDICION:'+CONVERT(NVARCHAR(20),@activo);
  EXEC @op2_lock=sys.sp_getapplock @Resource=@op2_recurso,@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000;
  IF @op2_lock<0 THROW 51009,N'El equipo se está actualizando. Inténtalo de nuevo.',1;
  SELECT @op2_actual=a.VERSION,@op2_producto=a.ID_ITEM,@op2_familiaAnterior=i.ID_FAMILIA,@op2_marcaAnterior=i.MARCA,
   @op2_modeloAnterior=i.MODELO,@op2_serieAnterior=a.NUMERO_SERIE,@op2_ubicacionAnterior=a.ID_UBICACION_ACTUAL,@op2_estadoAnterior=a.ESTADO_REGISTRO
  FROM INV.ACTIVO a WITH(UPDLOCK,HOLDLOCK) JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM
  WHERE a.ID_ACTIVO=@activo AND a.ESTADO_REGISTRO<>2 AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1;
  IF @op2_actual IS NULL THROW 51003,N'No encontramos el equipo dentro de tu acceso.',1;
  SET @op2_productoAnterior=@op2_producto;
  IF EXISTS(SELECT 1 FROM INV.ACTIVO_EDICION WHERE CLAVE=@op2_clave) BEGIN
   IF NOT EXISTS(SELECT 1 FROM INV.ACTIVO_EDICION WHERE CLAVE=@op2_clave AND ID_ACTIVO=@activo AND ID_USUARIO=@usuario
    AND CONVERT(NVARCHAR(MAX),SOLICITUD)=CONVERT(NVARCHAR(MAX),@datos))
    THROW 51009,N'Este intento corresponde a otra actualización.',1;
   COMMIT; RETURN;
  END;
  SELECT @op2_actualValor=VERSION_EDICION FROM INV.ACTIVO_VALORACION WITH(UPDLOCK,HOLDLOCK) WHERE ID_ACTIVO=@activo;
  IF @op2_actual<>@op2_version OR (@op2_actualValor IS NULL AND @op2_versionValor IS NOT NULL)
   OR (@op2_actualValor IS NOT NULL AND (@op2_versionValor IS NULL OR @op2_actualValor<>@op2_versionValor))
   THROW 51009,N'Los datos cambiaron en otra sesión. Recarga la ficha antes de guardar.',1;
  -- Nunca sustituye solicitud, autorización, despacho ni recepción de movimientos.
  IF @op2_estado<>@op2_estadoAnterior OR ISNULL(@op2_ubicacion,-1)<>ISNULL(@op2_ubicacionAnterior,-1)
   THROW 51002,N'Para cambiar la ubicación o el estado, registra un movimiento del equipo.',1;
  IF @op2_responsable IS NOT NULL AND NOT EXISTS(SELECT 1 FROM SEC.USUARIO WHERE ID_USUARIO=@op2_responsable AND ESTADO_REGISTRO=1)
   THROW 51002,N'Selecciona un responsable activo.',1;
  IF NOT EXISTS(SELECT 1 FROM INV.FAMILIA_PRODUCTO WHERE ID_FAMILIA=@op2_familia AND ESTADO_REGISTRO=1)
   THROW 51002,N'Selecciona un tipo de equipo disponible.',1;
  IF ISNULL(@op2_serie,N'')<>ISNULL(@op2_serieAnterior,N'') AND @op2_serie IS NOT NULL
   AND EXISTS(SELECT 1 FROM INV.ACTIVO WITH(UPDLOCK,HOLDLOCK) WHERE NUMERO_SERIE=@op2_serie AND ID_ACTIVO<>@activo AND ESTADO_REGISTRO<>2)
   THROW 51009,N'Ya existe otro equipo con esa serie.',1;
  IF EXISTS(SELECT 1 FROM @op2_spec s WHERE NOT EXISTS(SELECT 1 FROM INV.FAMILIA_ESPECIFICACION f WHERE f.ID_FAMILIA=@op2_familia AND f.ID_ESPECIFICACION=s.id)
   AND NOT(@op2_familia=@op2_familiaAnterior AND EXISTS(SELECT 1 FROM INV.ACTIVO_ESPECIFICACION a WHERE a.ID_ACTIVO=@activo AND a.ID_ESPECIFICACION=s.id)))
   THROW 51002,N'Las características no corresponden al tipo seleccionado.',1;
  IF EXISTS(SELECT 1 FROM INV.FAMILIA_ESPECIFICACION f WHERE f.ID_FAMILIA=@op2_familia AND f.OBLIGATORIO=1
   AND NOT EXISTS(SELECT 1 FROM @op2_spec s WHERE s.id=f.ID_ESPECIFICACION))
   THROW 51002,N'Completa las características obligatorias.',1;
  IF EXISTS(SELECT 1 FROM @op2_spec s JOIN INV.ESPECIFICACION_TECNICA e ON e.ID_ESPECIFICACION=s.id
   WHERE (e.TIPO_DATO=2 AND TRY_CAST(s.valor AS DECIMAL(38,10)) IS NULL)
    OR (e.TIPO_DATO=3 AND s.valor NOT IN(N'0',N'1')) OR (e.TIPO_DATO=4 AND TRY_CAST(s.valor AS DATE) IS NULL))
   THROW 51002,N'Revisa el formato de las características.',1;
  SET @op2_antes=(SELECT a.*,i.MARCA,i.MODELO,i.ID_FAMILIA,
   (SELECT s.ID_ESPECIFICACION id,s.VALOR_TEXTO value FROM INV.ACTIVO_ESPECIFICACION s WHERE s.ID_ACTIVO=@activo ORDER BY s.ID_ESPECIFICACION FOR XML PATH('item'),ROOT('specifications'),TYPE),
   (SELECT v.* FROM INV.ACTIVO_VALORACION v WHERE v.ID_ACTIVO=@activo FOR XML PATH('valuation'),BINARY BASE64,TYPE)
   FROM INV.ACTIVO a JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM WHERE a.ID_ACTIVO=@activo FOR XML PATH('asset'),BINARY BASE64,TYPE);
  -- Crear una referencia propia impide heredar fotos de referencias ajenas al alcance.
  IF @op2_familia<>@op2_familiaAnterior OR ISNULL(@op2_marca,N'')<>ISNULL(@op2_marcaAnterior,N'') OR ISNULL(@op2_modelo,N'')<>ISNULL(@op2_modeloAnterior,N'') BEGIN
    INSERT INV.ITEM(DESCRIPCION,MARCA,MODELO,ID_FAMILIA,CREACION_USUARIO) VALUES(@op2_nombre,@op2_marca,@op2_modelo,@op2_familia,@usuario);
    SET @op2_producto=SCOPE_IDENTITY();
    -- Conservar la galería al crear una referencia corregida, sin tocar fotos de otras unidades.
    IF EXISTS(SELECT 1 FROM DOC.FOTO_PRODUCTO f WHERE f.ID_ITEM=@op2_productoAnterior AND f.ESTADO_REGISTRO=1
     AND NOT EXISTS(SELECT 1 FROM GUI_BF.dbo.FOTO_PRODUCTO_BINARIO b WHERE b.ID_FOTO=f.ID_FOTO))
     THROW 51002,N'No pudimos conservar una foto del equipo. Revisa sus archivos antes de guardar.',1;
    DECLARE @op2_fotos TABLE(origen UNIQUEIDENTIFIER PRIMARY KEY,destino UNIQUEIDENTIFIER NOT NULL);
    INSERT @op2_fotos SELECT ID_FOTO,NEWID() FROM DOC.FOTO_PRODUCTO WHERE ID_ITEM=@op2_productoAnterior AND ESTADO_REGISTRO=1;
    INSERT GUI_BF.dbo.FOTO_PRODUCTO_BINARIO(ID_FOTO,CONTENIDO,MINIATURA,FECHA)
     SELECT m.destino,b.CONTENIDO,b.MINIATURA,SYSUTCDATETIME() FROM @op2_fotos m
     JOIN GUI_BF.dbo.FOTO_PRODUCTO_BINARIO b ON b.ID_FOTO=m.origen;
    INSERT DOC.FOTO_PRODUCTO(ID_FOTO,ID_ITEM,ID_USUARIO,NOMBRE,SHA256,TAMANO,TAMANO_MINIATURA,ANCHO,ALTO,PRINCIPAL,ESTADO_REGISTRO,FECHA)
     SELECT m.destino,@op2_producto,@usuario,f.NOMBRE,f.SHA256,f.TAMANO,f.TAMANO_MINIATURA,f.ANCHO,f.ALTO,f.PRINCIPAL,1,SYSUTCDATETIME()
     FROM @op2_fotos m JOIN DOC.FOTO_PRODUCTO f ON f.ID_FOTO=m.origen;
  END;
  UPDATE INV.ACTIVO SET NOMBRE_PRODUCTO=@op2_nombre,ID_ITEM=@op2_producto,NUMERO_SERIE=@op2_serie,
   ID_RESPONSABLE=@op2_responsable,FECHA_ADQUISICION=@op2_adquisicion
   WHERE ID_ACTIVO=@activo;
  DELETE INV.ACTIVO_ESPECIFICACION WHERE ID_ACTIVO=@activo;
  INSERT INV.ACTIVO_ESPECIFICACION(ID_ACTIVO,ID_ESPECIFICACION,VALOR_TEXTO) SELECT @activo,id,valor FROM @op2_spec;
  IF @datos.exist('/request/valuation')=1 BEGIN
   DECLARE @op2_categoria INT=TRY_CAST(@datos.value('(/request/valuation/accountingCategoryId/text())[1]','nvarchar(20)') AS INT),
    @op2_precio DECIMAL(18,2)=TRY_CAST(@datos.value('(/request/valuation/unitPrice/text())[1]','nvarchar(50)') AS DECIMAL(18,2)),
    @op2_residual DECIMAL(18,2)=TRY_CAST(@datos.value('(/request/valuation/residualValue/text())[1]','nvarchar(50)') AS DECIMAL(18,2)),
    @op2_deprecia BIT=TRY_CAST(@datos.value('(/request/valuation/depreciable/text())[1]','varchar(8)') AS BIT),
    @op2_meses INT=TRY_CAST(NULLIF(@datos.value('(/request/valuation/usefulLifeMonths/text())[1]','nvarchar(20)'),N'') AS INT),
    @op2_fechaTexto NVARCHAR(30)=NULLIF(@datos.value('(/request/valuation/availableForUseDate/text())[1]','nvarchar(30)'),N''),@op2_fechaUso DATE;
   SET @op2_fechaUso=TRY_CAST(@op2_fechaTexto AS DATE);
   IF @op2_precio IS NULL OR @op2_precio NOT BETWEEN 0 AND 999999999999.99 OR @op2_residual IS NULL OR @op2_residual NOT BETWEEN 0 AND @op2_precio
    OR @op2_deprecia IS NULL OR (@op2_deprecia=1 AND (@op2_meses IS NULL OR @op2_meses NOT BETWEEN 1 AND 1200))
    OR (@op2_deprecia=0 AND @op2_meses IS NOT NULL) OR (@op2_fechaTexto IS NOT NULL AND @op2_fechaUso IS NULL) OR @op2_fechaUso<@op2_adquisicion
    THROW 51002,N'Revisa precio, residual, vida útil y fecha de puesta en uso.',1;
   IF NOT EXISTS(SELECT 1 FROM INV.POLITICA_DEPRECIACION WHERE ID_CATEGORIA=@op2_categoria)
    THROW 51002,N'Selecciona una categoría contable.',1;
   IF @op2_actualValor IS NULL
    INSERT INV.ACTIVO_VALORACION(ID_ACTIVO,ID_CATEGORIA,CATEGORIA,CUENTA,REVISION,PRECIO,RESIDUAL,DEPRECIABLE,VIDA_MESES,FECHA_USO,ID_USUARIO)
    SELECT @activo,ID_CATEGORIA,NOMBRE,CUENTA,REVISION,@op2_precio,@op2_residual,@op2_deprecia,@op2_meses,@op2_fechaUso,@usuario
    FROM INV.POLITICA_DEPRECIACION WHERE ID_CATEGORIA=@op2_categoria;
   ELSE
    UPDATE v SET ID_CATEGORIA=p.ID_CATEGORIA,
     CATEGORIA=CASE WHEN v.ID_CATEGORIA=p.ID_CATEGORIA THEN v.CATEGORIA ELSE p.NOMBRE END,
     CUENTA=CASE WHEN v.ID_CATEGORIA=p.ID_CATEGORIA THEN v.CUENTA ELSE p.CUENTA END,
     REVISION=CASE WHEN v.ID_CATEGORIA=p.ID_CATEGORIA THEN v.REVISION ELSE p.REVISION END,
     PRECIO=@op2_precio,RESIDUAL=@op2_residual,DEPRECIABLE=@op2_deprecia,VIDA_MESES=@op2_meses,FECHA_USO=@op2_fechaUso,ID_USUARIO=@usuario,FECHA_REGISTRO=SYSUTCDATETIME()
    FROM INV.ACTIVO_VALORACION v JOIN INV.POLITICA_DEPRECIACION p ON p.ID_CATEGORIA=@op2_categoria WHERE v.ID_ACTIVO=@activo;
  END ELSE IF @op2_actualValor IS NOT NULL THROW 51002,N'La valoración existente debe conservarse o corregirse, no borrarse.',1;
  -- La ficha no crea eventos operativos: el Kardex pertenece a Movimientos.
  SET @op2_despues=(SELECT a.*,i.MARCA,i.MODELO,i.ID_FAMILIA,
   (SELECT s.ID_ESPECIFICACION id,s.VALOR_TEXTO value FROM INV.ACTIVO_ESPECIFICACION s WHERE s.ID_ACTIVO=@activo ORDER BY s.ID_ESPECIFICACION FOR XML PATH('item'),ROOT('specifications'),TYPE),
   (SELECT v.* FROM INV.ACTIVO_VALORACION v WHERE v.ID_ACTIVO=@activo FOR XML PATH('valuation'),BINARY BASE64,TYPE)
   FROM INV.ACTIVO a JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM WHERE a.ID_ACTIVO=@activo FOR XML PATH('asset'),BINARY BASE64,TYPE);
  INSERT INV.ACTIVO_EDICION(CLAVE,ID_ACTIVO,ID_USUARIO,MOTIVO,ANTES,DESPUES,SOLICITUD)
   VALUES(@op2_clave,@activo,@usuario,@op2_motivo,@op2_antes,@op2_despues,@datos);
  INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO,DETALLE)
   VALUES(@usuario,30,2,@activo,LEFT(N'Ficha actualizada: '+@op2_motivo,500));
  COMMIT;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK;
  THROW;
 END CATCH;
END;
   RETURN;
  END
  ELSE IF @tipo=3
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de INV.sp_ActivoEliminar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 IF SEC.fnEsAdministrador(@usuario)=0 OR SEC.fnTienePermiso(@usuario,304)=0 OR SEC.fnTienePermiso(@usuario,301)=0
 THROW 51003,N'Solo un administrador puede eliminar registros de activos.',1;
 BEGIN TRANSACTION;
 BEGIN TRY
 DECLARE @op3_estado INT,@op3_ubicacion INT,@op3_motivo NVARCHAR(1000);
 SELECT @op3_estado=ESTADO_REGISTRO,@op3_ubicacion=ID_UBICACION_ACTUAL FROM INV.ACTIVO WITH(UPDLOCK,HOLDLOCK) WHERE ID_ACTIVO=@activo;
 IF @op3_estado IS NULL THROW 51004,N'Activo inexistente.',1;
 IF SEC.fnPuedeActivo(@usuario,@activo)=0 THROW 51003,N'Activo fuera de alcance.',1;
 IF @op3_estado=2 THROW 51009,N'Este registro ya fue eliminado.',1;
 SET @op3_motivo=INV.fnBloqueoAnulacionActivo(@activo);
 IF @op3_motivo IS NOT NULL THROW 51009,@op3_motivo,1;
 UPDATE INV.ACTIVO SET ESTADO_REGISTRO=2 WHERE ID_ACTIVO=@activo;
 INSERT INV.KARDEX_MOVIMIENTO(ID_ACTIVO,ID_TIPO_MOVIMIENTO,ID_UBICACION_ORIGEN,ORIGEN_HISTORICO,ID_USUARIO_EJECUTA,ID_ESTADO_EVENTO,OBSERVACIONES)
 VALUES(@activo,9,@op3_ubicacion,INV.fnRutaUbicacion(@op3_ubicacion),@usuario,2,N'Anulación de registro de activo');
 INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO,DETALLE) VALUES(@usuario,30,304,@activo,N'Anulación de registro de activo');
 COMMIT;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK;THROW;END CATCH;
END;
   RETURN;
  END
  ELSE IF @tipo=4
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de INV.sp_ActivoCambiarNombre; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnTienePermiso(@usuario,302)=0 OR SEC.fnTienePermiso(@usuario,504)=0
  THROW 51003,N'No tiene permiso para editar activos.',1;
 SET @nombre=LTRIM(RTRIM(@nombre));
 IF NULLIF(@nombre,N'') IS NULL THROW 51002,N'Escriba el nombre del producto.',1;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @op4_actual NVARCHAR(200);
  SELECT @op4_actual=COALESCE(a.NOMBRE_PRODUCTO,i.DESCRIPCION)
   FROM INV.ACTIVO a WITH(UPDLOCK,HOLDLOCK) JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM
   WHERE a.ID_ACTIVO=@activo AND a.ESTADO_REGISTRO<>2 AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1;
  IF @op4_actual IS NULL THROW 51003,N'Activo inexistente o fuera de su alcance.',1;
  IF @op4_actual COLLATE Latin1_General_100_BIN2 <> @anterior COLLATE Latin1_General_100_BIN2
   THROW 51009,N'El nombre cambió en otra sesión. Actualice el inventario antes de editar.',1;
  IF @op4_actual COLLATE Latin1_General_100_BIN2 <> @nombre COLLATE Latin1_General_100_BIN2
  BEGIN
   UPDATE INV.ACTIVO SET NOMBRE_PRODUCTO=@nombre WHERE ID_ACTIVO=@activo;
   INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO,DETALLE)
    VALUES(@usuario,30,2,@activo,LEFT(N'Nombre: '+@op4_actual+N' -> '+@nombre,500));
  END;
  SELECT ID_ACTIVO id,CODIGO_PATRIMONIAL code,TOKEN_QR token,@nombre name FROM INV.ACTIVO WHERE ID_ACTIVO=@activo;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK;
  THROW;
 END CATCH;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.SQL_EGRESO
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
   -- Implementación de INV.sp_EgresoDocumento; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF SEC.fnEsAdministrador(@usuario)=0 OR SEC.fnTienePermiso(@usuario,1502)=0 OR SEC.fnTienePermiso(@usuario,1501)=0
 THROW 51003,N'Solo un administrador puede asociar documentos de salida.',1;
 BEGIN TRANSACTION;
 BEGIN TRY
 IF NOT EXISTS(SELECT 1 FROM INV.EGRESO WITH(UPDLOCK,HOLDLOCK) WHERE ID_EGRESO=@id)
 THROW 51004,N'Egreso inexistente.',1;
 IF EXISTS(SELECT 1 FROM INV.MOVIMIENTO WHERE ID_EGRESO=@id AND SEC.fnPuedeMovimientoEgreso(@usuario,ID_MOVIMIENTO)=0)
 THROW 51003,N'Egreso fuera de alcance.',1;
 IF NOT EXISTS(SELECT 1 FROM DOC.DOCUMENTO WITH(UPDLOCK,HOLDLOCK) WHERE ID_DOCUMENTO=@documento AND ESTADO_REGISTRO=1
 AND (ID_USUARIO=@usuario OR EXISTS(SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@usuario AND ID_UBICACION IS NULL)))
 THROW 51003,N'Documento inexistente o fuera de alcance.',1;
 IF NOT EXISTS(SELECT 1 FROM DOC.EGRESO_DOCUMENTO WHERE ID_EGRESO=@id AND ID_DOCUMENTO=@documento)
 BEGIN
 INSERT DOC.EGRESO_DOCUMENTO VALUES(@id,@documento);
 INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO) VALUES(@usuario,150,1502,@id);
 END;
 COMMIT;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.SQL_INVENTARIO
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
   -- Implementación de INV.sp_InventarioRegistrar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF SEC.fnTienePermiso(@usuario,302)=0 OR SEC.fnTienePermiso(@usuario,1402)=0
  THROW 51003,N'Necesita permisos para registrar inventario e ingresos.',1;
 DECLARE @local_clave UNIQUEIDENTIFIER=TRY_CAST(@datos.value('(/request/idempotencyKey/text())[1]','nvarchar(50)') AS UNIQUEIDENTIFIER),
  @local_ubicacion INT=@datos.value('(/request/locationId/text())[1]','int'),
  @local_tercero INT=TRY_CAST(@datos.value('(/request/institutionId/text())[1]','nvarchar(20)') AS INT),
  @local_responsable INT=TRY_CAST(@datos.value('(/request/responsibleId/text())[1]','nvarchar(20)') AS INT),
  @local_operacion BIGINT,@local_nuevo BIGINT,@local_bloqueo INT,@local_xml XML,@local_documentos XML,@local_lineas XML,
  @local_recurso NVARCHAR(255),@local_ordinal INT,@local_familia INT,@local_producto INT,@local_cantidad INT,@local_n INT,@local_detalle INT,
  @local_linea XML,@local_serie NVARCHAR(100),@local_especificaciones XML,@local_nombre NVARCHAR(200),@local_marca NVARCHAR(80),@local_modelo NVARCHAR(80);
 IF @local_clave IS NULL OR @datos.value('count(/request/lines/item)','int') NOT BETWEEN 1 AND 100
  THROW 51002,N'Recepción inválida.',1;
 IF NOT EXISTS(SELECT 1 FROM SEC.fnUbicaciones(@usuario) WHERE ID_UBICACION=@local_ubicacion)
  THROW 51003,N'Ubicación fuera de su alcance.',1;
 IF (@local_tercero IS NULL AND @datos.exist('/request/newInstitution')=0)
  OR (@local_tercero IS NOT NULL AND @datos.exist('/request/newInstitution')=1)
  THROW 51002,N'Seleccione un proveedor o registre uno nuevo.',1;
 IF @local_responsable IS NOT NULL AND NOT EXISTS(SELECT 1 FROM SEC.USUARIO WHERE ID_USUARIO=@local_responsable AND ESTADO_REGISTRO=1)
  THROW 51002,N'Responsable inexistente o inactivo.',1;

 DECLARE @local_filas TABLE(ordinal INT IDENTITY PRIMARY KEY,familia INT,producto INT,cantidad INT,precio DECIMAL(18,2),datos XML);
 INSERT @local_filas(familia,producto,cantidad,precio,datos)
 SELECT n.value('(familyId/text())[1]','int'),TRY_CAST(n.value('(productId/text())[1]','nvarchar(20)') AS INT),
  n.value('(quantity/text())[1]','int'),TRY_CAST(NULLIF(n.value('(unitPrice/text())[1]','nvarchar(50)'),N'') AS DECIMAL(18,2)),n.query('.')
 FROM @datos.nodes('/request/lines/item') x(n);
 IF EXISTS(SELECT 1 FROM @local_filas WHERE cantidad NOT BETWEEN 1 AND 1000 OR precio<0)
  OR (SELECT SUM(cantidad) FROM @local_filas)>1000 THROW 51002,N'Registre entre 1 y 1000 unidades por recepción.',1;
 IF EXISTS(SELECT 1 FROM @local_filas WHERE datos.value('count(/item/serials/item)','int') NOT IN(0,cantidad))
  THROW 51002,N'Indique una serie por unidad o deje la lista vacía.',1;
 IF EXISTS(SELECT serie FROM (SELECT LTRIM(RTRIM(s.n.value('(text())[1]','nvarchar(100)'))) serie
  FROM @local_filas f CROSS APPLY f.datos.nodes('/item/serials/item') s(n)) series
  WHERE NULLIF(serie,N'') IS NOT NULL GROUP BY serie HAVING COUNT(*)>1)
  THROW 51002,N'No repita números de serie.',1;
 BEGIN TRY
  BEGIN TRAN;
  SET @local_recurso=N'INVENTARIO:'+CONVERT(NVARCHAR(36),@local_clave);
  EXEC @local_bloqueo=sys.sp_getapplock @Resource=@local_recurso,@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000;
  IF @local_bloqueo<0 THROW 51009,N'La recepción se está procesando; reintente.',1;
  IF EXISTS(SELECT 1 FROM INV.REGISTRO_LOTE WHERE CLAVE=@local_clave) BEGIN
   -- GUI_REINTENTO_ANULADO
   IF EXISTS(SELECT 1 FROM INV.REGISTRO_LOTE l JOIN INV.OPERACION o ON o.ID_OPERACION=l.ID_OPERACION WHERE l.CLAVE=@local_clave AND o.ESTADO_REGISTRO=2)
    THROW 51009,N'El ingreso de esta petición fue anulado; no se puede reactivar mediante un reintento.',1;
   IF NOT EXISTS(SELECT 1 FROM INV.REGISTRO_LOTE WHERE CLAVE=@local_clave AND ID_USUARIO=@usuario
    AND ID_OPERACION IS NOT NULL AND CONVERT(NVARCHAR(MAX),DATOS)=CONVERT(NVARCHAR(MAX),@datos))
    THROW 51009,N'La clave ya pertenece a otra solicitud.',1;
  END ELSE BEGIN
   INSERT INV.REGISTRO_LOTE(CLAVE,ID_USUARIO,DATOS) VALUES(@local_clave,@usuario,@datos);
   IF @local_tercero IS NULL BEGIN
    IF @datos.exist('/request/newInstitution/id')=1
     OR @datos.value('(/request/newInstitution/stateId/text())[1]','nvarchar(20)') NOT IN(N'',N'1')
     THROW 51002,N'El proveedor nuevo debe estar activo y sin ID previo.',1;
    SET @local_xml=(SELECT @datos.query('/request/newInstitution/*') FOR XML PATH('request'),TYPE);
    EXEC INV.SQL_REGISTRO @usuario=@usuario,@tipo=703,@datos=@local_xml,@resultadoId=@local_nuevo OUTPUT,@devolver=0;
    SET @local_tercero=CONVERT(INT,@local_nuevo);
   END;
   -- Orden estable de tipos: dos recepciones mixtas bloquean sus contadores en el mismo orden.
   DECLARE modelos CURSOR LOCAL FAST_FORWARD FOR SELECT ordinal,familia,producto,datos FROM @local_filas ORDER BY familia,ordinal;
   OPEN modelos; FETCH NEXT FROM modelos INTO @local_ordinal,@local_familia,@local_producto,@local_linea;
   WHILE @@FETCH_STATUS=0 BEGIN
    IF NOT EXISTS(SELECT 1 FROM INV.FAMILIA_PRODUCTO WHERE ID_FAMILIA=@local_familia AND ESTADO_REGISTRO=1)
     THROW 51002,N'Tipo de producto inexistente o inactivo.',1;
    IF @local_producto IS NULL BEGIN
     SET @local_nombre=NULLIF(LTRIM(RTRIM(@local_linea.value('(/item/name/text())[1]','nvarchar(200)'))),N'');
     SET @local_marca=NULLIF(LTRIM(RTRIM(@local_linea.value('(/item/brand/text())[1]','nvarchar(80)'))),N'');
     SET @local_modelo=NULLIF(LTRIM(RTRIM(@local_linea.value('(/item/model/text())[1]','nvarchar(80)'))),N'');
     IF @local_nombre IS NULL THROW 51002,N'Indique el nombre del producto.',1;
     SET @local_recurso=N'MODELO:'+CONVERT(NVARCHAR(20),@local_familia);
     EXEC @local_bloqueo=sys.sp_getapplock @Resource=@local_recurso,@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000;
     IF @local_bloqueo<0 THROW 51009,N'El tipo se está modificando; reintente.',1;
     -- Reutilizar la referencia evita duplicar el mismo modelo en cada compra.
     SELECT @local_producto=MIN(ID_ITEM) FROM INV.ITEM WHERE ID_FAMILIA=@local_familia AND ESTADO_REGISTRO=1
      AND DESCRIPCION=@local_nombre AND ISNULL(MARCA,N'')=ISNULL(@local_marca,N'') AND ISNULL(MODELO,N'')=ISNULL(@local_modelo,N'');
     IF @local_producto IS NULL BEGIN
      SET @local_xml=(SELECT @local_nombre name,@local_marca brand,@local_modelo model,@local_familia familyId FOR XML PATH('request'),TYPE);
      EXEC INV.SQL_REGISTRO @usuario=@usuario,@tipo=202,@datos=@local_xml,@resultadoId=@local_nuevo OUTPUT,@devolver=0;
      SET @local_producto=CONVERT(INT,@local_nuevo);
     END;
     UPDATE @local_filas SET producto=@local_producto WHERE ordinal=@local_ordinal;
    END;
    IF NOT EXISTS(SELECT 1 FROM INV.ITEM WHERE ID_ITEM=@local_producto AND ID_FAMILIA=@local_familia AND ESTADO_REGISTRO=1)
     THROW 51002,N'El modelo no pertenece al tipo seleccionado.',1;
    FETCH NEXT FROM modelos INTO @local_ordinal,@local_familia,@local_producto,@local_linea;
   END;
   CLOSE modelos; DEALLOCATE modelos;
   IF EXISTS(SELECT producto FROM @local_filas GROUP BY producto HAVING COUNT(*)>1)
    THROW 51002,N'Agrupe las unidades del mismo modelo en una línea.',1;

   DECLARE @local_docs TABLE(id INT PRIMARY KEY);
   INSERT @local_docs SELECT n.value('(text())[1]','int') FROM @datos.nodes('/request/documentIds/item') x(n);
   DECLARE comprobantes CURSOR LOCAL FAST_FORWARD FOR SELECT n.query('.') FROM @datos.nodes('/request/documents/item') x(n);
   OPEN comprobantes; FETCH NEXT FROM comprobantes INTO @local_linea;
   WHILE @@FETCH_STATUS=0 BEGIN
    SET @local_xml=(SELECT @local_tercero institutionId,@local_linea.query('/item/*') FOR XML PATH('request'),TYPE);
    EXEC INV.SQL_REGISTRO @usuario=@usuario,@tipo=702,@datos=@local_xml,@resultadoId=@local_nuevo OUTPUT,@devolver=0;
    INSERT @local_docs VALUES(CONVERT(INT,@local_nuevo));
    FETCH NEXT FROM comprobantes INTO @local_linea;
   END;
   CLOSE comprobantes; DEALLOCATE comprobantes;
   SET @local_documentos=(SELECT id [item] FROM @local_docs ORDER BY id FOR XML PATH(''),ROOT('documentIds'),TYPE);
   SET @local_lineas=(SELECT producto productId,cantidad quantity,precio unitPrice FROM @local_filas ORDER BY ordinal FOR XML PATH('item'),ROOT('lines'),TYPE);
   SET @local_xml=(SELECT @datos.value('(/request/typeId/text())[1]','int') typeId,@local_tercero institutionId,
    @datos.value('(/request/date/text())[1]','date') [date],@datos.value('(/request/reason/text())[1]','nvarchar(500)') reason,
    @local_lineas,@local_documentos FOR XML PATH('request'),TYPE);
   EXEC INV.SQL_REGISTRO @usuario=@usuario,@tipo=704,@datos=@local_xml,@resultadoId=@local_operacion OUTPUT,@devolver=0;
   UPDATE INV.REGISTRO_LOTE SET ID_OPERACION=@local_operacion WHERE CLAVE=@local_clave;

   DECLARE unidades CURSOR LOCAL FAST_FORWARD FOR SELECT producto,cantidad,datos FROM @local_filas ORDER BY familia,ordinal;
   OPEN unidades; FETCH NEXT FROM unidades INTO @local_producto,@local_cantidad,@local_linea;
   WHILE @@FETCH_STATUS=0 BEGIN
    SELECT @local_detalle=ID_DETALLE FROM INV.OPERACION_DETALLE WHERE ID_OPERACION=@local_operacion AND ID_ITEM=@local_producto;
    SET @local_especificaciones=@local_linea.query('/item/specifications');
    SET @local_n=1;
    WHILE @local_n<=@local_cantidad BEGIN
     SET @local_serie=NULLIF(LTRIM(RTRIM(@local_linea.value('(/item/serials/item[position()=sql:variable("@local_n")]/text())[1]','nvarchar(100)'))),N'');
     SET @local_xml=(SELECT @local_detalle intakeLineId,@local_ubicacion locationId,@local_responsable responsibleId,@local_serie serial,@local_especificaciones
      FOR XML PATH('request'),TYPE);
     EXEC INV.SQL_REGISTRO @usuario=@usuario,@tipo=302,@datos=@local_xml,@resultadoId=@local_nuevo OUTPUT,@devolver=0;
     UPDATE INV.ACTIVO SET ID_LOTE_REGISTRO=@local_clave WHERE ID_ACTIVO=@local_nuevo;
     -- Instantánea contable por unidad. Un cambio posterior de política no reescribe el pasado.
     DECLARE @local_precioValor DECIMAL(18,2)=TRY_CAST(@local_linea.value('(/item/unitPrice/text())[1]','nvarchar(50)') AS DECIMAL(18,2)),
      @local_categoriaValor INT=TRY_CAST(@local_linea.value('(/item/accountingCategoryId/text())[1]','nvarchar(20)') AS INT),
      @local_fechaValorTexto NVARCHAR(30)=NULLIF(@local_linea.value('(/item/availableForUseDate/text())[1]','nvarchar(30)'),N''),
      @local_fechaValor DATE;
     SET @local_fechaValor=TRY_CAST(@local_fechaValorTexto AS DATE);
     IF @local_precioValor IS NULL OR @local_precioValor NOT BETWEEN 0 AND 999999999999.99
      OR (@local_fechaValorTexto IS NOT NULL AND @local_fechaValor IS NULL)
      THROW 51002,N'Indique precio por unidad en PEN y una fecha de uso válida u omítala si está pendiente.',1;
     INSERT INV.ACTIVO_VALORACION(ID_ACTIVO,ID_CATEGORIA,CATEGORIA,CUENTA,REVISION,PRECIO,RESIDUAL,DEPRECIABLE,VIDA_MESES,FECHA_USO,ID_USUARIO)
      SELECT @local_nuevo,ID_CATEGORIA,NOMBRE,CUENTA,REVISION,@local_precioValor,
       ROUND(@local_precioValor*RESIDUAL_PORCENTAJE/100,2),DEPRECIABLE,VIDA_MESES,@local_fechaValor,@usuario
      FROM INV.POLITICA_DEPRECIACION WITH(HOLDLOCK) WHERE ID_CATEGORIA=@local_categoriaValor;
     IF @@ROWCOUNT=0 THROW 51002,N'Seleccione la categoría contable de cada producto.',1;
     SET @local_n+=1;
    END;
    FETCH NEXT FROM unidades INTO @local_producto,@local_cantidad,@local_linea;
   END;
   CLOSE unidades; DEALLOCATE unidades;
  END;
  COMMIT;
  SELECT a.ID_ACTIVO id,a.CODIGO_PATRIMONIAL code,a.TOKEN_QR token,a.NUMERO_SERIE serial,
   COALESCE(a.NOMBRE_PRODUCTO,i.DESCRIPCION) name,f.NOMBRE family,l.ID_OPERACION intakeId
  FROM INV.ACTIVO a JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM JOIN INV.FAMILIA_PRODUCTO f ON f.ID_FAMILIA=i.ID_FAMILIA
  JOIN INV.REGISTRO_LOTE l ON l.CLAVE=a.ID_LOTE_REGISTRO
  WHERE l.CLAVE=@local_clave AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1 ORDER BY a.ID_ACTIVO;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK;
  THROW;
 END CATCH;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.SQL_MOVIMIENTO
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
   -- Implementación de INV.sp_LoteMovimientoReservar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,402)=0 THROW 51003,N'No tiene permiso para movimientos.',1;
 -- Una lectura de tabla materializa la transacción implícita iniciada por JDBC.
 DECLARE @op1_probe UNIQUEIDENTIFIER;
 SELECT @op1_probe=CLAVE FROM INV.LOTE_MOVIMIENTO WHERE CLAVE=@clave;
 IF @@TRANCOUNT=0 THROW 51002,N'El lote requiere una transacción activa.',1;
 DECLARE @op1_lock INT,@op1_resource NVARCHAR(255)=N'GUI_LOTE_MOVIMIENTO_'+CONVERT(NVARCHAR(36),@clave);
 EXEC @op1_lock=sys.sp_getapplock @Resource=@op1_resource,@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000;
 IF @op1_lock<0 THROW 51009,N'El lote se está procesando. Reintente con la misma solicitud.',1;
 IF EXISTS(SELECT 1 FROM INV.LOTE_MOVIMIENTO WHERE CLAVE=@clave)
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM INV.LOTE_MOVIMIENTO WHERE CLAVE=@clave AND ID_USUARIO=@usuario AND HUELLA=@huella)
   THROW 51009,N'La clave del lote corresponde a otros datos.',1;
 END
 ELSE INSERT INV.LOTE_MOVIMIENTO(CLAVE,ID_USUARIO,HUELLA) VALUES(@clave,@usuario,@huella);
END;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de INV.sp_MovimientoVincularLote; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,402)=0 THROW 51003,N'Permiso insuficiente.',1;
 IF NOT EXISTS(SELECT 1 FROM INV.LOTE_MOVIMIENTO WHERE CLAVE=@clave AND ID_USUARIO=@usuario)
 THROW 51003,N'Lote fuera de alcance.',1;
 IF NOT EXISTS(SELECT 1 FROM INV.MOVIMIENTO WITH(UPDLOCK,HOLDLOCK) WHERE ID_MOVIMIENTO=@movimiento
 AND ID_USUARIO_SOLICITA=@usuario AND SEC.fnPuedeActivo(@usuario,ID_ACTIVO)=1
 AND (CLAVE_LOTE IS NULL OR CLAVE_LOTE=@clave))
 THROW 51003,N'Movimiento fuera de alcance o de otro lote.',1;
 UPDATE INV.MOVIMIENTO SET CLAVE_LOTE=@clave WHERE ID_MOVIMIENTO=@movimiento AND CLAVE_LOTE IS NULL;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.SQL_REGISTRO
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
   -- Implementación de INV.sp_Gestionar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF @datos IS NULL OR @datos.value('count(/request)','int')<>1 THROW 51002,N'Payload inválido.',1;
 DECLARE @local_permiso INT=CASE WHEN @tipo=202 THEN 302 WHEN @tipo=703 THEN 1302 WHEN @tipo=704 THEN 1402 WHEN @tipo IN(1103,1104) THEN 1102 ELSE @tipo END;
 IF SEC.fnTienePermiso(@usuario,@local_permiso)=0 THROW 51003,N'Permiso insuficiente.',1;
 DECLARE @local_id INT=TRY_CAST(NULLIF(@datos.value('(/request/id/text())[1]','nvarchar(4000)'),N'') AS INT),@local_activo INT=TRY_CAST(NULLIF(@datos.value('(/request/assetId/text())[1]','nvarchar(4000)'),N'') AS INT),
 @local_ubicacion INT=TRY_CAST(NULLIF(@datos.value('(/request/locationId/text())[1]','nvarchar(4000)'),N'') AS INT),@local_nombre NVARCHAR(200)=NULLIF(@datos.value('(/request/name/text())[1]','nvarchar(4000)'),N''),@local_nuevo BIGINT,
 @local_tipo INT=TRY_CAST(NULLIF(@datos.value('(/request/typeId/text())[1]','nvarchar(4000)'),N'') AS INT),@local_tercero INT=TRY_CAST(NULLIF(@datos.value('(/request/institutionId/text())[1]','nvarchar(4000)'),N'') AS INT);
 -- GUI_SOLO_ADMIN_EDITAR: crear conserva el permiso propio, editar exige Administrador.
 IF @local_id IS NOT NULL AND @tipo IN(202,502,703) AND SEC.fnTienePermiso(@usuario,504)=0
  THROW 51003,N'Editar registros está reservado al Administrador.',1;
 BEGIN TRY
 BEGIN TRAN;
 IF @tipo=202
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM INV.FAMILIA_PRODUCTO WHERE ID_FAMILIA=TRY_CAST(NULLIF(@datos.value('(/request/familyId/text())[1]','nvarchar(4000)'),N'') AS INT) AND ESTADO_REGISTRO=1) THROW 51002,N'Tipo de producto inválido.',1;
  IF @local_id IS NOT NULL AND EXISTS(SELECT 1 FROM INV.ACTIVO WHERE ID_ITEM=@local_id)
   AND (SELECT ID_FAMILIA FROM INV.ITEM WHERE ID_ITEM=@local_id)<>TRY_CAST(@datos.value('(/request/familyId/text())[1]','nvarchar(20)') AS INT)
   THROW 51002,N'El modelo ya tiene activos; su tipo no puede cambiar.',1;
  IF @local_id IS NULL BEGIN
   INSERT INV.ITEM(DESCRIPCION,MARCA,MODELO,ID_FAMILIA,CREACION_USUARIO)
   VALUES(@local_nombre,NULLIF(@datos.value('(/request/brand/text())[1]','nvarchar(4000)'),N''),NULLIF(@datos.value('(/request/model/text())[1]','nvarchar(4000)'),N''),NULLIF(@datos.value('(/request/familyId/text())[1]','nvarchar(4000)'),N''),@usuario);
   SET @local_nuevo=SCOPE_IDENTITY();
  END ELSE BEGIN
   UPDATE INV.ITEM SET DESCRIPCION=@local_nombre,MARCA=NULLIF(@datos.value('(/request/brand/text())[1]','nvarchar(4000)'),N''),MODELO=NULLIF(@datos.value('(/request/model/text())[1]','nvarchar(4000)'),N''),ID_FAMILIA=NULLIF(@datos.value('(/request/familyId/text())[1]','nvarchar(4000)'),N'') WHERE ID_ITEM=@local_id;
   IF @@ROWCOUNT=0 THROW 51004,N'Producto inexistente.',1;
   SET @local_nuevo=@local_id;
  END
 END
 ELSE IF @tipo=1103
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM SYST.PARAMETRO_VALOR WHERE ID_PARAMETRO_VALOR=TRY_CAST(NULLIF(@datos.value('(/request/categoryId/text())[1]','nvarchar(4000)'),N'') AS INT) AND ID_PARAMETRO_TIPO=1) THROW 51002,N'Categoría inválida.',1;
  INSERT INV.FAMILIA_PRODUCTO(NOMBRE,ID_CATEGORIA_PARAM) VALUES(@local_nombre,NULLIF(@datos.value('(/request/categoryId/text())[1]','nvarchar(4000)'),N'')); SET @local_nuevo=SCOPE_IDENTITY();
 END
 ELSE IF @tipo=1102
 BEGIN
  INSERT SYST.PARAMETRO_VALOR(ID_PARAMETRO_TIPO,VALOR_CODIGO,VALOR_TEXTO)
  VALUES(NULLIF(@datos.value('(/request/groupId/text())[1]','nvarchar(4000)'),N''),NULLIF(@datos.value('(/request/code/text())[1]','nvarchar(4000)'),N''),@local_nombre); SET @local_nuevo=SCOPE_IDENTITY();
 END
 ELSE IF @tipo=503
 BEGIN
  DECLARE @local_ubicDeleteLock INT;
  EXEC @local_ubicDeleteLock=sys.sp_getapplock @Resource='GUI_UBICACIONES',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=5000;
  IF @local_ubicDeleteLock<0 THROW 51009,N'La estructura está siendo modificada. Reintente.',1;
  IF NOT EXISTS(SELECT 1 FROM SEC.fnUbicaciones(@usuario) WHERE ID_UBICACION=@local_id)
   THROW 51003,N'Ubicación inexistente o fuera de su alcance.',1;
  IF NOT EXISTS(SELECT 1 FROM INV.UBICACION WITH(UPDLOCK,HOLDLOCK) WHERE ID_UBICACION=@local_id AND ESTADO_REGISTRO<>2)
   THROW 51004,N'La ubicación ya fue eliminada o no existe.',1;
  IF EXISTS(SELECT 1 FROM INV.UBICACION WHERE ID_UBICACION_PADRE=@local_id AND ESTADO_REGISTRO<>2)
   THROW 51009,N'La ubicación contiene otros espacios. Gestione primero las ubicaciones hijas.',1;
  IF EXISTS(SELECT 1 FROM INV.ACTIVO WHERE ID_UBICACION_ACTUAL=@local_id)
   THROW 51009,N'La ubicación tiene activos asignados. Trasládelos primero.',1;
  IF EXISTS(SELECT 1 FROM INV.MOVIMIENTO WHERE (ID_UBICACION_ORIGEN=@local_id OR ID_UBICACION_DESTINO=@local_id) AND ESTADO_REGISTRO IN(201,202,204))
   THROW 51009,N'La ubicación participa en movimientos pendientes.',1;
  IF EXISTS(SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_UBICACION=@local_id)
   THROW 51009,N'La ubicación está asignada como alcance de usuarios. Modifique esas asignaciones primero.',1;
  UPDATE INV.UBICACION SET ESTADO_REGISTRO=2 WHERE ID_UBICACION=@local_id;
  SET @local_nuevo=@local_id;
 END
 ELSE IF @tipo=502
 BEGIN
  DECLARE @local_padre INT=TRY_CAST(NULLIF(@datos.value('(/request/parentId/text())[1]','nvarchar(4000)'),N'') AS INT);
  IF @local_padre IS NOT NULL AND NOT EXISTS(SELECT 1 FROM SEC.fnUbicaciones(@usuario) WHERE ID_UBICACION=@local_padre) THROW 51003,N'Ubicación padre fuera de su alcance.',1;
  IF @local_padre IS NULL AND NOT EXISTS(SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@usuario AND ID_UBICACION IS NULL) THROW 51003,N'Solo alcance global puede crear raíces.',1;
  IF NOT EXISTS(SELECT 1 FROM SYST.PARAMETRO_VALOR WHERE ID_PARAMETRO_VALOR=@local_tipo AND ID_PARAMETRO_TIPO=2) THROW 51002,N'Tipo de espacio inválido.',1;
  -- Reparentar exige control global: evita mover un subárbol fuera del alcance y producir ciclos concurrentes.
  IF @local_id IS NOT NULL BEGIN
   IF NOT EXISTS(SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@usuario AND ID_UBICACION IS NULL) THROW 51003,N'Reestructurar requiere alcance global.',1;
   DECLARE @local_lock INT;
   EXEC @local_lock=sys.sp_getapplock @Resource='GUI_UBICACIONES',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=5000;
   IF @local_lock<0 THROW 51009,N'La estructura está siendo modificada.',1;
   DECLARE @local_ciclo BIT=0;
   WITH hijos AS(SELECT ID_UBICACION FROM INV.UBICACION WHERE ID_UBICACION=@local_id UNION ALL
    SELECT u.ID_UBICACION FROM INV.UBICACION u JOIN hijos h ON u.ID_UBICACION_PADRE=h.ID_UBICACION)
   SELECT @local_ciclo=1 FROM hijos WHERE ID_UBICACION=@local_padre OPTION(MAXRECURSION 100);
   IF @local_ciclo=1 THROW 51002,N'La ubicación produciría un ciclo.',1;
   UPDATE INV.UBICACION SET NOMBRE=@local_nombre,ID_TIPO_ESPACIO_PARAM=@local_tipo,ID_UBICACION_PADRE=@local_padre,ID_RESPONSABLE=NULLIF(@datos.value('(/request/responsibleId/text())[1]','nvarchar(4000)'),N'') WHERE ID_UBICACION=@local_id;
   IF @@ROWCOUNT=0 THROW 51004,N'Ubicación inexistente.',1;
   SET @local_nuevo=@local_id;
  END ELSE BEGIN

   DECLARE @local_ubicAutoLock INT;
   EXEC @local_ubicAutoLock=sys.sp_getapplock @Resource='GUI_UBICACIONES',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=5000;
   IF @local_ubicAutoLock<0 THROW 51009,N'La estructura está siendo modificada. Reintente.',1;
   IF EXISTS(SELECT 1 FROM INV.UBICACION WHERE ISNULL(ID_UBICACION_PADRE,0)=ISNULL(@local_padre,0) AND LTRIM(RTRIM(NOMBRE))=LTRIM(RTRIM(@local_nombre)) AND ESTADO_REGISTRO<>2)
    THROW 51009,N'Ya existe un espacio con ese nombre en la ubicación elegida.',1;
   DECLARE @local_ubicAutoCode VARCHAR(50),@local_ubicAutoNext BIGINT,@local_ubicAutoResp INT;
   SET @local_ubicAutoResp=TRY_CAST(NULLIF(@datos.value('(/request/responsibleId/text())[1]','nvarchar(4000)'),N'') AS INT);
   IF @local_ubicAutoResp IS NULL AND @local_padre IS NOT NULL
    SELECT @local_ubicAutoResp=ID_RESPONSABLE FROM INV.UBICACION WHERE ID_UBICACION=@local_padre;
   WHILE 1=1
   BEGIN
    SELECT @local_ubicAutoNext=NEXT VALUE FOR INV.SEQ_CODIGO_UBICACION;
    SET @local_ubicAutoCode='UBI-'+REPLICATE('0',CASE WHEN LEN(CONVERT(VARCHAR(20),@local_ubicAutoNext))<6 THEN 6-LEN(CONVERT(VARCHAR(20),@local_ubicAutoNext)) ELSE 0 END)+CONVERT(VARCHAR(20),@local_ubicAutoNext);
    IF NOT EXISTS(SELECT 1 FROM INV.UBICACION WHERE CODIGO=@local_ubicAutoCode) BREAK;
   END;
   INSERT INV.UBICACION(CODIGO,NOMBRE,ID_TIPO_ESPACIO_PARAM,ID_UBICACION_PADRE,ID_RESPONSABLE)
   VALUES(@local_ubicAutoCode,@local_nombre,@local_tipo,@local_padre,@local_ubicAutoResp); SET @local_nuevo=SCOPE_IDENTITY();
  END
 END
 ELSE IF @tipo=1303
 BEGIN
  -- GUI_PROVEEDOR_BAJA_LOGICA: nunca DELETE ni cascadas sobre documentos/ingresos.
  IF SEC.fnEsAdministrador(@usuario)=0 THROW 51003,N'Solo el Administrador puede eliminar proveedores.',1;
  IF NOT EXISTS(SELECT 1 FROM INV.TERCERO WITH(UPDLOCK,HOLDLOCK) WHERE ID_TERCERO=@local_id)
   THROW 51004,N'Proveedor inexistente.',1;
  IF EXISTS(SELECT 1 FROM INV.TERCERO WHERE ID_TERCERO=@local_id AND ESTADO_REGISTRO=2)
   THROW 51009,N'El proveedor ya fue eliminado.',1;
  UPDATE INV.TERCERO SET ESTADO_REGISTRO=2 WHERE ID_TERCERO=@local_id;
  SET @local_nuevo=@local_id;
 END
 ELSE IF @tipo=703
 BEGIN
  DECLARE @local_estadoTercero INT=COALESCE(TRY_CAST(NULLIF(@datos.value('(/request/stateId/text())[1]','nvarchar(4000)'),N'') AS INT),1);
  IF @local_estadoTercero NOT IN(0,1) THROW 51002,N'Estado de proveedor inválido.',1;
  DECLARE @local_documentoTercero NVARCHAR(30)=NULLIF(@datos.value('(/request/document/text())[1]','nvarchar(30)'),N''),
   @local_contactoTercero NVARCHAR(150)=NULLIF(@datos.value('(/request/contact/text())[1]','nvarchar(150)'),N''),
   @local_correoTercero NVARCHAR(150)=NULLIF(@datos.value('(/request/email/text())[1]','nvarchar(150)'),N''),
   @local_telefonoTercero NVARCHAR(40)=NULLIF(@datos.value('(/request/phone/text())[1]','nvarchar(40)'),N''),
   @local_direccionTercero NVARCHAR(250)=NULLIF(@datos.value('(/request/address/text())[1]','nvarchar(250)'),N'');
  IF @local_id IS NULL BEGIN
   INSERT INV.TERCERO(DOCUMENTO,NOMBRE,CONTACTO,CORREO,TELEFONO,DIRECCION,ESTADO_REGISTRO)
   VALUES(@local_documentoTercero,@local_nombre,@local_contactoTercero,@local_correoTercero,@local_telefonoTercero,@local_direccionTercero,@local_estadoTercero);
   SET @local_nuevo=SCOPE_IDENTITY();
  END ELSE BEGIN
   UPDATE INV.TERCERO SET DOCUMENTO=@local_documentoTercero,NOMBRE=@local_nombre,CONTACTO=@local_contactoTercero,CORREO=@local_correoTercero,
    TELEFONO=@local_telefonoTercero,DIRECCION=@local_direccionTercero,ESTADO_REGISTRO=@local_estadoTercero WHERE ID_TERCERO=@local_id AND ESTADO_REGISTRO<>2;
   IF @@ROWCOUNT=0 THROW 51004,N'Proveedor inexistente.',1;
   SET @local_nuevo=@local_id;
  END
 END
 ELSE IF @tipo=702
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM INV.TERCERO WITH(HOLDLOCK) WHERE ID_TERCERO=@local_tercero AND ESTADO_REGISTRO=1)
   THROW 51002,N'El proveedor o institución no existe o está inactivo.',1;
  IF NOT EXISTS(SELECT 1 FROM SYST.PARAMETRO_VALOR WHERE ID_PARAMETRO_VALOR=@local_tipo AND ID_PARAMETRO_TIPO=3) THROW 51002,N'Tipo de documento inválido.',1;
  INSERT DOC.DOCUMENTO(ID_TIPO_DOCUMENTO,ID_TERCERO,NUMERO,FECHA,MONTO,ID_USUARIO)
  VALUES(@local_tipo,@local_tercero,NULLIF(@datos.value('(/request/number/text())[1]','nvarchar(4000)'),N''),NULLIF(@datos.value('(/request/date/text())[1]','nvarchar(4000)'),N''),NULLIF(@datos.value('(/request/amount/text())[1]','nvarchar(4000)'),N''),@usuario); SET @local_nuevo=SCOPE_IDENTITY();
 END
 ELSE IF @tipo=1403
 BEGIN
  -- GUI_ANULAR_INGRESO: bloqueo, validación y escritura forman una sola transacción.
  IF SEC.fnEsAdministrador(@usuario)=0 OR SEC.fnTienePermiso(@usuario,1401)=0
   THROW 51003,N'Solo el Administrador puede anular ingresos.',1;
  DECLARE @local_anulaEstado INT,@local_anulaTipo INT,@local_anulaN INT,@local_anulaTotal INT,@local_anulaBlock NVARCHAR(600);
  SELECT @local_anulaEstado=ESTADO_REGISTRO,@local_anulaTipo=ID_TIPO_MOVIMIENTO FROM INV.OPERACION WITH(UPDLOCK,HOLDLOCK) WHERE ID_OPERACION=@local_id;
  IF @local_anulaEstado IS NULL THROW 51004,N'Ingreso inexistente.',1;
  IF @local_anulaEstado<>1 THROW 51009,N'El ingreso ya fue anulado.',1;
  IF NOT EXISTS(SELECT 1 FROM INV.TIPO_MOVIMIENTO WHERE ID_TIPO_MOVIMIENTO=@local_anulaTipo AND MODO=1)
   THROW 51002,N'El registro no corresponde a un ingreso.',1;
  IF NOT EXISTS(SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@usuario AND ID_UBICACION IS NULL)
   AND NOT EXISTS(SELECT 1 FROM INV.OPERACION_DETALLE d JOIN INV.ACTIVO a ON a.ID_DETALLE_INGRESO=d.ID_DETALLE WHERE d.ID_OPERACION=@local_id AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1)
   THROW 51003,N'Ingreso fuera de su alcance.',1;
  SELECT @local_anulaTotal=ISNULL(SUM(CANTIDAD),0) FROM INV.OPERACION_DETALLE WITH(UPDLOCK,HOLDLOCK) WHERE ID_OPERACION=@local_id;
  SELECT @local_anulaN=COUNT(*) FROM INV.ACTIVO a WITH(UPDLOCK,HOLDLOCK)
   JOIN INV.OPERACION_DETALLE d ON d.ID_DETALLE=a.ID_DETALLE_INGRESO WHERE d.ID_OPERACION=@local_id;
  IF @local_anulaN<>@local_anulaTotal THROW 51009,N'El ingreso tiene unidades pendientes de registrar; no se puede anular.',1;
  IF EXISTS(SELECT 1 FROM INV.ACTIVO a JOIN INV.OPERACION_DETALLE d ON d.ID_DETALLE=a.ID_DETALLE_INGRESO WHERE d.ID_OPERACION=@local_id AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=0)
   THROW 51003,N'No tiene alcance sobre todas las unidades del ingreso.',1;
  SELECT TOP(1) @local_anulaBlock=INV.fnBloqueoAnulacionActivo(a.ID_ACTIVO)
   FROM INV.ACTIVO a JOIN INV.OPERACION_DETALLE d ON d.ID_DETALLE=a.ID_DETALLE_INGRESO
   WHERE d.ID_OPERACION=@local_id AND INV.fnBloqueoAnulacionActivo(a.ID_ACTIVO) IS NOT NULL ORDER BY a.ID_ACTIVO;
  IF @local_anulaBlock IS NOT NULL THROW 51009,@local_anulaBlock,1;
  UPDATE a SET ESTADO_REGISTRO=2 FROM INV.ACTIVO a JOIN INV.OPERACION_DETALLE d ON d.ID_DETALLE=a.ID_DETALLE_INGRESO WHERE d.ID_OPERACION=@local_id;
  UPDATE INV.OPERACION SET ESTADO_REGISTRO=2 WHERE ID_OPERACION=@local_id;
  INSERT INV.KARDEX_MOVIMIENTO(ID_ACTIVO,ID_TIPO_MOVIMIENTO,ID_UBICACION_ORIGEN,ORIGEN_HISTORICO,DESTINO_HISTORICO,ID_USUARIO_EJECUTA,ID_ESTADO_EVENTO,OBSERVACIONES)
   SELECT a.ID_ACTIVO,8,a.ID_UBICACION_ACTUAL,INV.fnRutaUbicacion(a.ID_UBICACION_ACTUAL),N'Ingreso anulado',@usuario,2,N'Anulación del ingreso '+(SELECT CODIGO_INGRESO FROM INV.OPERACION WHERE ID_OPERACION=@local_id)+N'. Se conservan ID, código patrimonial y QR.'
   FROM INV.ACTIVO a JOIN INV.OPERACION_DETALLE d ON d.ID_DETALLE=a.ID_DETALLE_INGRESO WHERE d.ID_OPERACION=@local_id;
  SET @local_nuevo=@local_id;
 END
 ELSE IF @tipo=704
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM INV.TERCERO WITH(HOLDLOCK) WHERE ID_TERCERO=@local_tercero AND ESTADO_REGISTRO=1)
   THROW 51002,N'El proveedor o institución no existe o está inactivo.',1;
  IF NOT EXISTS(SELECT 1 FROM INV.TIPO_MOVIMIENTO WHERE ID_TIPO_MOVIMIENTO=@local_tipo AND MODO=1) THROW 51002,N'Tipo de ingreso inválido.',1;
  IF NOT EXISTS(SELECT 1 FROM @datos.nodes('/request/lines/item') x(n)) THROW 51002,N'Agregue productos al ingreso.',1;
  IF EXISTS(SELECT 1 FROM @datos.nodes('/request/documentIds/item') d(n) LEFT JOIN DOC.DOCUMENTO doc ON doc.ID_DOCUMENTO=d.n.value('(text())[1]','int')
   WHERE doc.ID_DOCUMENTO IS NULL OR doc.ID_TERCERO<>@local_tercero OR NOT(doc.ID_USUARIO=@usuario OR EXISTS(SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@usuario AND ID_UBICACION IS NULL))) THROW 51003,N'Documento inexistente, de otro emisor o sin acceso.',1;
  -- GUI_CORRELATIVO_INGRESO: contador transaccional, independiente del IDENTITY.
  DECLARE @local_ingresoNumero INT,@local_ingresoCodigo VARCHAR(24);
  SELECT @local_ingresoNumero=ULTIMO+1 FROM INV.CORRELATIVO_INGRESO WITH(UPDLOCK,HOLDLOCK) WHERE ID=1;
  UPDATE INV.CORRELATIVO_INGRESO SET ULTIMO=@local_ingresoNumero WHERE ID=1;
  SET @local_ingresoCodigo=INV.fnCodigoIngreso(@local_ingresoNumero);
  INSERT INV.OPERACION(CODIGO_INGRESO,ID_TIPO_MOVIMIENTO,ID_TERCERO,FECHA,OBSERVACIONES,ID_USUARIO)
  VALUES(@local_ingresoCodigo,@local_tipo,@local_tercero,NULLIF(@datos.value('(/request/date/text())[1]','nvarchar(4000)'),N''),NULLIF(@datos.value('(/request/reason/text())[1]','nvarchar(4000)'),N''),@usuario); SET @local_nuevo=SCOPE_IDENTITY();
  INSERT INV.OPERACION_DETALLE(ID_OPERACION,ID_ITEM,CANTIDAD,VALOR_UNITARIO)
  SELECT @local_nuevo,productId,quantity,unitPrice FROM (SELECT x.n.value('(productId/text())[1]','int') productId,x.n.value('(quantity/text())[1]','int') quantity,TRY_CAST(NULLIF(x.n.value('(unitPrice/text())[1]','nvarchar(50)'),N'') AS DECIMAL(18,2)) unitPrice FROM @datos.nodes('/request/lines/item') x(n)) lineas;
  INSERT DOC.OPERACION_DOCUMENTO SELECT @local_nuevo,d.n.value('(text())[1]','int') FROM @datos.nodes('/request/documentIds/item') d(n);
 END
 ELSE IF @tipo=302
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM SEC.fnUbicaciones(@usuario) WHERE ID_UBICACION=@local_ubicacion) THROW 51003,N'Ubicación fuera de su alcance.',1;
  DECLARE @local_detalle INT=TRY_CAST(NULLIF(@datos.value('(/request/intakeLineId/text())[1]','nvarchar(4000)'),N'') AS INT),@local_item INT,@local_cantidad INT,@local_ingresoTipo INT;
  SELECT @local_item=d.ID_ITEM,@local_cantidad=d.CANTIDAD,@local_ingresoTipo=o.ID_TIPO_MOVIMIENTO FROM INV.OPERACION_DETALLE d WITH(UPDLOCK,HOLDLOCK)
   JOIN INV.OPERACION o WITH(HOLDLOCK) ON o.ID_OPERACION=d.ID_OPERACION WHERE d.ID_DETALLE=@local_detalle AND o.ESTADO_REGISTRO=1
   AND (o.ID_USUARIO=@usuario OR EXISTS(SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@usuario AND ID_UBICACION IS NULL));
  IF @local_item IS NULL THROW 51002,N'Detalle de ingreso inexistente.',1;
  IF (SELECT COUNT(*) FROM INV.ACTIVO WHERE ID_DETALLE_INGRESO=@local_detalle)>=@local_cantidad THROW 51009,N'Las unidades del ingreso ya fueron registradas.',1;
  DECLARE @local_familiaCodigo INT,@local_prefijoCodigo VARCHAR(16),@local_numeroCodigo BIGINT,@local_codigoAsignado VARCHAR(50);
  SELECT @local_familiaCodigo=ID_FAMILIA FROM INV.ITEM WHERE ID_ITEM=@local_item;
  -- La fila del tipo serializa altas concurrentes de cualquier marca o modelo del mismo tipo.
  IF NOT EXISTS(SELECT 1 FROM INV.CORRELATIVO_TIPO WITH(UPDLOCK,HOLDLOCK) WHERE ID_FAMILIA=@local_familiaCodigo)
   INSERT INV.CORRELATIVO_TIPO(ID_FAMILIA,PREFIJO) VALUES(@local_familiaCodigo,'T'+CONVERT(VARCHAR(10),@local_familiaCodigo));
  SELECT @local_prefijoCodigo=PREFIJO,@local_numeroCodigo=ULTIMO+1 FROM INV.CORRELATIVO_TIPO WITH(UPDLOCK,HOLDLOCK) WHERE ID_FAMILIA=@local_familiaCodigo;
  UPDATE INV.CORRELATIVO_TIPO SET ULTIMO=@local_numeroCodigo WHERE ID_FAMILIA=@local_familiaCodigo;
  SET @local_codigoAsignado=@local_prefijoCodigo+'-'+CASE WHEN @local_numeroCodigo<1000000 THEN RIGHT('000000'+CONVERT(VARCHAR(20),@local_numeroCodigo),6) ELSE CONVERT(VARCHAR(20),@local_numeroCodigo) END;
  INSERT INV.ACTIVO(CODIGO_PATRIMONIAL,NUMERO_SERIE,ID_ITEM,ID_DETALLE_INGRESO,ID_UBICACION_ACTUAL,ID_RESPONSABLE)
  VALUES(@local_codigoAsignado,NULLIF(NULLIF(@datos.value('(/request/serial/text())[1]','nvarchar(4000)'),N''),''),@local_item,@local_detalle,@local_ubicacion,NULLIF(@datos.value('(/request/responsibleId/text())[1]','nvarchar(4000)'),N''));
  SET @local_nuevo=SCOPE_IDENTITY();
  IF EXISTS(SELECT 1 FROM (SELECT x.n.value('(id/text())[1]','int') id,x.n.value('(value/text())[1]','nvarchar(500)') value FROM @datos.nodes('/request/specifications/item') x(n)) s
   LEFT JOIN INV.FAMILIA_ESPECIFICACION c ON c.ID_ESPECIFICACION=s.id AND c.ID_FAMILIA=(SELECT ID_FAMILIA FROM INV.ITEM WHERE ID_ITEM=@local_item)
   LEFT JOIN INV.ESPECIFICACION_TECNICA e ON e.ID_ESPECIFICACION=s.id
   WHERE c.ID_ESPECIFICACION IS NULL OR NULLIF(LTRIM(RTRIM(s.value)),'') IS NULL
   OR(e.TIPO_DATO=2 AND TRY_CAST(s.value AS DECIMAL(20,6)) IS NULL)
   OR(e.TIPO_DATO=3 AND s.value NOT IN('0','1')) OR(e.TIPO_DATO=4 AND TRY_CAST(s.value AS DATE) IS NULL)) THROW 51002,N'Especificación incompatible o valor inválido.',1;
  INSERT INV.ACTIVO_ESPECIFICACION SELECT @local_nuevo,id,value FROM (SELECT x.n.value('(id/text())[1]','int') id,x.n.value('(value/text())[1]','nvarchar(500)') value FROM @datos.nodes('/request/specifications/item') x(n)) s;
  IF EXISTS(SELECT 1 FROM INV.FAMILIA_ESPECIFICACION c JOIN INV.ITEM i ON i.ID_ITEM=@local_item AND i.ID_FAMILIA=c.ID_FAMILIA
   WHERE c.OBLIGATORIO=1 AND NOT EXISTS(SELECT 1 FROM INV.ACTIVO_ESPECIFICACION s WHERE s.ID_ACTIVO=@local_nuevo AND s.ID_ESPECIFICACION=c.ID_ESPECIFICACION)) THROW 51002,N'Complete las especificaciones obligatorias.',1;
  INSERT INV.KARDEX_MOVIMIENTO(ID_ACTIVO,ID_TIPO_MOVIMIENTO,ID_UBICACION_DESTINO,DESTINO_HISTORICO,ID_USUARIO_EJECUTA,ID_ESTADO_EVENTO,OBSERVACIONES)
  SELECT @local_nuevo,@local_ingresoTipo,@local_ubicacion,INV.fnRutaUbicacion(@local_ubicacion),@usuario,203,N'Registro de unidad física' FROM INV.UBICACION WHERE ID_UBICACION=@local_ubicacion;
 END
 ELSE IF @tipo=402
 BEGIN
 /* GUI_NO_ANULAR_ACTIVO_MANUAL */ IF @local_tipo=9 THROW 51002,N'Tipo de movimiento no permitido.',1;

  IF @local_tipo=8 THROW 51003,N'Use la anulación administrativa del ingreso.',1;
  IF SEC.fnPuedeActivo(@usuario,@local_activo)=0 THROW 51003,N'Activo fuera de su alcance.',1;
  DECLARE @local_modo INT,@local_requiere BIT,@local_origen INT,@local_estadoActivo INT,@local_token UNIQUEIDENTIFIER=TRY_CAST(NULLIF(@datos.value('(/request/idempotencyKey/text())[1]','nvarchar(4000)'),N'') AS UNIQUEIDENTIFIER);
  SELECT @local_modo=MODO,@local_requiere=REQUIERE_TERCERO FROM INV.TIPO_MOVIMIENTO WHERE ID_TIPO_MOVIMIENTO=@local_tipo;
  SELECT @local_origen=ID_UBICACION_ACTUAL,@local_estadoActivo=ESTADO_REGISTRO FROM INV.ACTIVO WITH(UPDLOCK,HOLDLOCK) WHERE ID_ACTIVO=@local_activo;
  IF @local_estadoActivo NOT IN(10,11) OR @local_modo IS NULL OR @local_modo=1 THROW 51002,N'El activo o tipo de movimiento no admite esta operación.',1;
  IF @local_modo=2 AND (@local_ubicacion IS NULL OR @local_ubicacion=@local_origen) THROW 51002,N'Seleccione un destino diferente al origen.',1;
  IF @local_modo=2 AND NOT EXISTS(SELECT 1 FROM SEC.fnUbicaciones(@usuario) WHERE ID_UBICACION=@local_ubicacion) THROW 51003,N'Destino fuera de su alcance.',1;
  IF @local_modo=3 AND @local_ubicacion IS NOT NULL THROW 51002,N'Una salida externa no tiene destino interno.',1;
  IF @local_requiere=1 AND @local_tercero IS NULL THROW 51002,N'Indique la institución destinataria.',1;
  IF @local_token IS NULL THROW 51002,N'Clave de idempotencia requerida.',1;
  IF EXISTS(SELECT 1 FROM INV.MOVIMIENTO WHERE CLAVE_IDEMPOTENCIA=@local_token)
  BEGIN
   IF NOT EXISTS(SELECT 1 FROM INV.MOVIMIENTO WHERE CLAVE_IDEMPOTENCIA=@local_token AND ID_USUARIO_SOLICITA=@usuario AND ID_ACTIVO=@local_activo AND ID_TIPO_MOVIMIENTO=@local_tipo AND ISNULL(ID_UBICACION_DESTINO,0)=ISNULL(@local_ubicacion,0) AND ISNULL(ID_TERCERO,0)=ISNULL(@local_tercero,0) AND MOTIVO=NULLIF(@datos.value('(/request/reason/text())[1]','nvarchar(4000)'),N'')) THROW 51009,N'Clave de idempotencia usada para otra solicitud.',1;
   SELECT @local_nuevo=ID_MOVIMIENTO FROM INV.MOVIMIENTO WHERE CLAVE_IDEMPOTENCIA=@local_token;
  END ELSE BEGIN
   IF @local_tercero IS NOT NULL AND NOT EXISTS(SELECT 1 FROM INV.TERCERO WITH(HOLDLOCK) WHERE ID_TERCERO=@local_tercero AND ESTADO_REGISTRO=1)
    THROW 51002,N'La institución está inactiva o eliminada. Seleccione otra.',1;
   INSERT INV.MOVIMIENTO(ID_ACTIVO,ID_TIPO_MOVIMIENTO,ID_UBICACION_ORIGEN,ID_UBICACION_DESTINO,ID_TERCERO,ID_USUARIO_SOLICITA,MOTIVO,CLAVE_IDEMPOTENCIA)
   VALUES(@local_activo,@local_tipo,@local_origen,@local_ubicacion,@local_tercero,@usuario,NULLIF(@datos.value('(/request/reason/text())[1]','nvarchar(4000)'),N''),@local_token); SET @local_nuevo=SCOPE_IDENTITY();
   INSERT INV.KARDEX_MOVIMIENTO(ID_ACTIVO,ID_MOVIMIENTO,ID_TIPO_MOVIMIENTO,ID_UBICACION_ORIGEN,ID_UBICACION_DESTINO,ORIGEN_HISTORICO,DESTINO_HISTORICO,ID_USUARIO_EJECUTA,ID_ESTADO_EVENTO,OBSERVACIONES)
   SELECT @local_activo,@local_nuevo,@local_tipo,@local_origen,@local_ubicacion,INV.fnRutaUbicacion(@local_origen),COALESCE(INV.fnRutaUbicacion(@local_ubicacion),(SELECT NOMBRE FROM INV.TERCERO WHERE ID_TERCERO=@local_tercero)),@usuario,201,NULLIF(@datos.value('(/request/reason/text())[1]','nvarchar(4000)'),N'');
  END
 END
 ELSE IF @tipo IN(403,404,405)
 BEGIN
  DECLARE @local_mov BIGINT=TRY_CAST(NULLIF(@datos.value('(/request/movementId/text())[1]','nvarchar(4000)'),N'') AS BIGINT),@local_estado INT,@local_destino INT,@local_movOrigen INT,@local_autoriza INT,@local_movTipo INT,@local_nuevoEstado INT;
  SELECT @local_activo=ID_ACTIVO,@local_estado=ESTADO_REGISTRO,@local_destino=ID_UBICACION_DESTINO,@local_movOrigen=ID_UBICACION_ORIGEN,@local_autoriza=ID_USUARIO_AUTORIZA,@local_movTipo=ID_TIPO_MOVIMIENTO FROM INV.MOVIMIENTO WITH(UPDLOCK,HOLDLOCK) WHERE ID_MOVIMIENTO=@local_mov;
  IF @local_activo IS NULL THROW 51004,N'Movimiento inexistente.',1;
  IF SEC.fnPuedeActivo(@usuario,@local_activo)=0 THROW 51003,N'Activo fuera de su alcance.',1;
  IF @local_destino IS NOT NULL AND NOT EXISTS(SELECT 1 FROM SEC.fnUbicaciones(@usuario) WHERE ID_UBICACION=@local_destino) THROW 51003,N'Destino fuera de su alcance.',1;
  /* GUI_EGRESO_WORKFLOW */
 IF @local_movTipo IN(4,7) AND SEC.fnEsAdministrador(@usuario)=0
 THROW 51003,N'Solo un administrador puede autorizar y confirmar salidas definitivas.',1;
 IF (@tipo=403 AND @local_estado<>201) OR (@tipo=404 AND @local_estado<>204) OR (@tipo=405 AND @local_estado<>202) THROW 51009,N'El movimiento cambió de estado. Recargue la lista.',1;
  SET @local_nuevoEstado=CASE @tipo WHEN 403 THEN 204 WHEN 404 THEN 202 ELSE 203 END;
  UPDATE INV.MOVIMIENTO SET ESTADO_REGISTRO=@local_nuevoEstado,
   ID_USUARIO_AUTORIZA=CASE WHEN @tipo=403 THEN @usuario ELSE ID_USUARIO_AUTORIZA END,
   ID_USUARIO_EJECUTA=CASE WHEN @tipo=404 THEN @usuario ELSE ID_USUARIO_EJECUTA END,
   ID_USUARIO_RECIBE=CASE WHEN @tipo=405 THEN @usuario ELSE ID_USUARIO_RECIBE END WHERE ID_MOVIMIENTO=@local_mov;
  IF @tipo=405
   UPDATE INV.ACTIVO SET ID_UBICACION_ACTUAL=@local_destino,ESTADO_REGISTRO=COALESCE(t.ESTADO_DESTINO,a.ESTADO_REGISTRO)
   FROM INV.ACTIVO a JOIN INV.TIPO_MOVIMIENTO t ON t.ID_TIPO_MOVIMIENTO=@local_movTipo WHERE a.ID_ACTIVO=@local_activo;
  INSERT INV.KARDEX_MOVIMIENTO(ID_ACTIVO,ID_MOVIMIENTO,ID_TIPO_MOVIMIENTO,ID_UBICACION_ORIGEN,ID_UBICACION_DESTINO,ORIGEN_HISTORICO,DESTINO_HISTORICO,ID_USUARIO_AUTORIZA,ID_USUARIO_EJECUTA,ID_ESTADO_EVENTO)
  SELECT @local_activo,@local_mov,@local_movTipo,@local_movOrigen,@local_destino,INV.fnRutaUbicacion(@local_movOrigen),COALESCE(INV.fnRutaUbicacion(@local_destino),(SELECT t.NOMBRE FROM INV.TERCERO t JOIN INV.MOVIMIENTO m ON m.ID_TERCERO=t.ID_TERCERO WHERE m.ID_MOVIMIENTO=@local_mov)),CASE WHEN @tipo=403 THEN @usuario ELSE @local_autoriza END,@usuario,@local_nuevoEstado;
  IF @tipo=405 AND @local_movTipo IN(4,7) EXEC INV.sp_EgresoRegistrar @usuario,@local_mov;
 SET @local_nuevo=@local_mov;
 END
 ELSE IF @tipo=602
 BEGIN
  IF SEC.fnPuedeActivo(@usuario,@local_activo)=0 THROW 51003,N'Activo fuera de su alcance.',1;
  IF NOT EXISTS(SELECT 1 FROM INV.ACTIVO WITH(UPDLOCK,HOLDLOCK) WHERE ID_ACTIVO=@local_activo AND ESTADO_REGISTRO<>2)
   THROW 51009,N'El activo fue eliminado; no admite nuevos mantenimientos.',1;
  INSERT INV.MANTENIMIENTO(ID_ACTIVO,FECHA_PROGRAMADA,DESCRIPCION,ID_TECNICO)
  VALUES(@local_activo,NULLIF(@datos.value('(/request/date/text())[1]','nvarchar(4000)'),N''),NULLIF(@datos.value('(/request/description/text())[1]','nvarchar(4000)'),N''),NULLIF(@datos.value('(/request/technicianId/text())[1]','nvarchar(4000)'),N'')); SET @local_nuevo=SCOPE_IDENTITY();
 END
 ELSE IF @tipo=1002
 BEGIN
  DECLARE @local_alock INT;
  EXEC @local_alock=sys.sp_getapplock @Resource='GUI_SEGURIDAD',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=5000;
  IF @local_alock<0 THROW 51009,N'Seguridad en modificación.',1;
  -- Mantiene un administrador de recuperación; los demás roles son editables.
  IF @local_id=1 THROW 51002,N'El rol de recuperación no se modifica; cree otro rol administrativo.',1;
  IF @local_id IS NULL BEGIN INSERT SEC.ROL(NOMBRE) VALUES(@local_nombre); SET @local_id=SCOPE_IDENTITY(); END
  ELSE UPDATE SEC.ROL SET NOMBRE=@local_nombre WHERE ID_ROL=@local_id;
  IF NOT EXISTS(SELECT 1 FROM SEC.ROL WHERE ID_ROL=@local_id) THROW 51004,N'Rol inexistente.',1;
  DELETE SEC.ROL_PERMISO WHERE ID_ROL=@local_id;
  INSERT SEC.ROL_PERMISO SELECT @local_id,x.n.value('(text())[1]','int') FROM @datos.nodes('/request/permissionIds/item') x(n); SET @local_nuevo=@local_id;
 END
 ELSE THROW 51002,N'Comando no admitido.',1;
 INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO) VALUES(@usuario,@local_permiso/10,@tipo,@local_nuevo);
 COMMIT;
 SET @resultadoId=@local_nuevo;
 IF @devolver=1 SELECT @local_nuevo id;
 END TRY BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK;
 THROW;
 END CATCH
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: INV.SQL_VALORACION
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
   -- Implementación de INV.sp_ValoracionInicial; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnTienePermiso(@usuario,302)=0 OR SEC.fnTienePermiso(@usuario,504)=0
  THROW 51003,N'Permiso insuficiente para valorar activos existentes.',1;
 DECLARE @local_precio DECIMAL(18,2)=TRY_CAST(@datos.value('(/request/unitPrice/text())[1]','nvarchar(50)') AS DECIMAL(18,2)),
  @local_categoria INT=TRY_CAST(@datos.value('(/request/accountingCategoryId/text())[1]','nvarchar(20)') AS INT),
  @local_fechaTexto NVARCHAR(30)=NULLIF(@datos.value('(/request/availableForUseDate/text())[1]','nvarchar(30)'),N''),
  @local_fecha DATE;
 SET @local_fecha=TRY_CAST(@local_fechaTexto AS DATE);
 IF @local_precio IS NULL OR @local_precio NOT BETWEEN 0 AND 999999999999.99 OR (@local_fechaTexto IS NOT NULL AND @local_fecha IS NULL)
  THROW 51002,N'Precio o fecha de puesta en uso inválidos.',1;
 BEGIN TRY
  BEGIN TRAN;
  IF NOT EXISTS(SELECT 1 FROM INV.ACTIVO WITH(UPDLOCK,HOLDLOCK) WHERE ID_ACTIVO=@activo
   AND ESTADO_REGISTRO IN(10,11) AND SEC.fnPuedeActivo(@usuario,ID_ACTIVO)=1)
   THROW 51003,N'Activo fuera de alcance o con salida/anulación definitiva.',1;
  IF EXISTS(SELECT 1 FROM INV.ACTIVO_VALORACION WHERE ID_ACTIVO=@activo) BEGIN
   -- Solo permite completar una fecha pendiente; no altera costo ni política ya registrados.
   UPDATE INV.ACTIVO_VALORACION SET FECHA_USO=@local_fecha WHERE ID_ACTIVO=@activo AND FECHA_USO IS NULL
    AND PRECIO=@local_precio AND ID_CATEGORIA=@local_categoria AND @local_fecha IS NOT NULL;
   IF @@ROWCOUNT=0 THROW 51009,N'La valoración ya existe. Solo puede completar una fecha de uso pendiente.',1;
  END ELSE BEGIN
   INSERT INV.ACTIVO_VALORACION(ID_ACTIVO,ID_CATEGORIA,CATEGORIA,CUENTA,REVISION,PRECIO,RESIDUAL,DEPRECIABLE,VIDA_MESES,FECHA_USO,ID_USUARIO)
    SELECT @activo,ID_CATEGORIA,NOMBRE,CUENTA,REVISION,@local_precio,ROUND(@local_precio*RESIDUAL_PORCENTAJE/100,2),DEPRECIABLE,VIDA_MESES,@local_fecha,@usuario
    FROM INV.POLITICA_DEPRECIACION WITH(HOLDLOCK) WHERE ID_CATEGORIA=@local_categoria;
   IF @@ROWCOUNT=0 THROW 51002,N'Seleccione una categoría contable válida.',1;
  END;
  INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO,DETALLE)
   VALUES(@usuario,30,2,@activo,LEFT(N'Valoración inicial PEN: '+CONVERT(NVARCHAR(MAX),@datos),500));
  COMMIT;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK;
  THROW;
 END CATCH;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: SEC.CON_ROL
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
   -- Implementación de SEC.sp_RolPermisos; conserva validación, alcance y transacción.
BEGIN SET NOCOUNT ON; IF SEC.fnTienePermiso(@usuario,1001)=0 THROW 51003,N'Permiso insuficiente.',1;
 SELECT ID_PERMISO id FROM SEC.ROL_PERMISO WHERE ID_ROL=@rol; END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: SEC.CON_USUARIO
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
   -- Implementación de SEC.sp_VersionClave; conserva validación, alcance y transacción.
BEGIN SET NOCOUNT ON;SELECT COALESCE((SELECT VERSION_CLAVE FROM SEC.USUARIO WHERE ID_USUARIO=@usuario AND ESTADO_REGISTRO=1),-1) version;END;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   -- Implementación de SEC.sp_Login; conserva validación, alcance y transacción.
BEGIN SET NOCOUNT ON;SELECT ID_USUARIO id,USERNAME username,PASSWORD_HASH passwordHash,VERSION_CLAVE passwordVersion,NOMBRE name
 FROM SEC.USUARIO WHERE USERNAME=@username AND ESTADO_REGISTRO=1;END;
   RETURN;
  END
  ELSE IF @tipo=3
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de SEC.sp_Identidad; conserva validación, alcance y transacción.
BEGIN SET NOCOUNT ON;
 SELECT DISTINCT u.ID_USUARIO id,u.USERNAME username,u.NOMBRE name,p.ID_PERMISO permissionId
 FROM SEC.USUARIO u LEFT JOIN SEC.USUARIO_ROL ur ON ur.ID_USUARIO=u.ID_USUARIO
 LEFT JOIN SEC.ROL r ON r.ID_ROL=ur.ID_ROL AND r.ESTADO_REGISTRO=1
 LEFT JOIN SEC.ROL_PERMISO rp ON rp.ID_ROL=r.ID_ROL
 LEFT JOIN SEC.PERMISO p ON p.ID_PERMISO=rp.ID_PERMISO AND SEC.fnTienePermiso(@usuario,p.ID_PERMISO)=1
 WHERE u.ID_USUARIO=@usuario AND u.ESTADO_REGISTRO=1;
END;
   RETURN;
  END
  ELSE IF @tipo=4
  BEGIN
   IF @usuario IS NULL OR @usuario<=0 THROW 51003,N'Sesión no válida.',1;
   -- Implementación de SEC.sp_UsuarioAsignaciones; conserva validación, alcance y transacción.
BEGIN SET NOCOUNT ON; IF SEC.fnTienePermiso(@usuario,901)=0 THROW 51003,N'Permiso insuficiente.',1;
 IF @vista=1 SELECT ID_ROL id FROM SEC.USUARIO_ROL WHERE ID_USUARIO=@id;
 IF @vista=2 SELECT ID_UBICACION id FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@id;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: SEC.SQL_RECUPERACION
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
   -- Implementación de SEC.sp_RecuperacionSolicitar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRANSACTION;
 BEGIN TRY
 DECLARE @op1_usuario INT,@op1_email NVARCHAR(150);
 SELECT @op1_usuario=ID_USUARIO,@op1_email=CORREO FROM SEC.USUARIO WITH(UPDLOCK,HOLDLOCK) WHERE CORREO=@correo AND ESTADO_REGISTRO=1;
 IF @op1_usuario IS NULL OR EXISTS(SELECT 1 FROM SEC.RECUPERACION_CLAVE WHERE ID_USUARIO=@op1_usuario AND FECHA>DATEADD(SECOND,-60,SYSUTCDATETIME()))
 OR (SELECT COUNT(*) FROM SEC.RECUPERACION_CLAVE WHERE ID_USUARIO=@op1_usuario AND FECHA>DATEADD(HOUR,-1,SYSUTCDATETIME()))>=5
 BEGIN COMMIT;SELECT CAST(NULL AS NVARCHAR(150)) email WHERE 1=0;RETURN;END;
 UPDATE SEC.RECUPERACION_CLAVE SET USADO=1 WHERE ID_USUARIO=@op1_usuario AND USADO=0;
 INSERT SEC.RECUPERACION_CLAVE(ID_SOLICITUD,ID_USUARIO,HASH_CODIGO,EXPIRA) VALUES(@solicitud,@op1_usuario,@hash,DATEADD(MINUTE,10,SYSUTCDATETIME()));
 COMMIT;SELECT @op1_email email;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK;THROW;END CATCH;
END;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   -- Implementación de SEC.sp_RecuperacionIntentar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRANSACTION;
 BEGIN TRY
 DECLARE @op2_stored VARBINARY(32),@op2_n INT,@op2_expires DATETIME2,@op2_used BIT,@op2_usuario INT,@op2_valid BIT=0;
 -- Orden de bloqueo consistente con solicitar: usuario y después su código.
 SELECT @op2_usuario=ID_USUARIO FROM SEC.RECUPERACION_CLAVE WHERE ID_SOLICITUD=@solicitud;
 DECLARE @op2_probe INT;SELECT @op2_probe=ID_USUARIO FROM SEC.USUARIO WITH(UPDLOCK,HOLDLOCK) WHERE ID_USUARIO=@op2_usuario;
 SELECT @op2_stored=HASH_CODIGO,@op2_n=INTENTOS,@op2_expires=EXPIRA,@op2_used=USADO,@op2_usuario=ID_USUARIO
 FROM SEC.RECUPERACION_CLAVE WITH(UPDLOCK,HOLDLOCK) WHERE ID_SOLICITUD=@solicitud;
 IF @op2_stored IS NOT NULL AND @op2_used=0 AND @op2_n<5 AND @op2_expires>SYSUTCDATETIME()
 BEGIN
 UPDATE SEC.RECUPERACION_CLAVE SET INTENTOS=INTENTOS+1 WHERE ID_SOLICITUD=@solicitud;
 IF @op2_stored=@hash AND EXISTS(SELECT 1 FROM SEC.USUARIO WHERE ID_USUARIO=@op2_usuario AND ESTADO_REGISTRO=1) SET @op2_valid=1;
 END;
 COMMIT;SELECT @op2_valid valid;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK;THROW;END CATCH;
END;
   RETURN;
  END
  ELSE IF @tipo=3
  BEGIN
   -- Implementación de SEC.sp_RecuperacionCompletar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRANSACTION;
 BEGIN TRY
 DECLARE @op3_usuario INT,@op3_valid BIT=0;
 SELECT @op3_usuario=ID_USUARIO FROM SEC.RECUPERACION_CLAVE WHERE ID_SOLICITUD=@solicitud;
 DECLARE @op3_probe INT;SELECT @op3_probe=ID_USUARIO FROM SEC.USUARIO WITH(UPDLOCK,HOLDLOCK) WHERE ID_USUARIO=@op3_usuario;
 SET @op3_usuario=NULL;
 SELECT @op3_usuario=r.ID_USUARIO FROM SEC.RECUPERACION_CLAVE r WITH(UPDLOCK,HOLDLOCK)
 WHERE ID_SOLICITUD=@solicitud AND HASH_CODIGO=@hash AND USADO=0 AND INTENTOS BETWEEN 1 AND 5 AND EXPIRA>SYSUTCDATETIME();
 IF @op3_usuario IS NOT NULL
 BEGIN
 UPDATE SEC.USUARIO SET PASSWORD_HASH=@clave,VERSION_CLAVE=VERSION_CLAVE+1 WHERE ID_USUARIO=@op3_usuario AND ESTADO_REGISTRO=1;
 IF @@ROWCOUNT=1
 BEGIN
 UPDATE SEC.RECUPERACION_CLAVE SET USADO=1 WHERE ID_USUARIO=@op3_usuario AND USADO=0;
 INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO,DETALLE) VALUES(@op3_usuario,90,903,@op3_usuario,N'Contraseña restablecida por correo');
 SET @op3_valid=1;
 END;
 END;
 COMMIT;SELECT @op3_valid valid;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK;THROW;END CATCH;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Contrato público: SEC.SQL_USUARIO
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
   -- Implementación de SEC.sp_UsuarioGuardar; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF SEC.fnTienePermiso(@usuario,902)=0 THROW 51003,N'No puede gestionar usuarios.',1;
 IF @estado NOT IN(0,1) THROW 51002,N'Estado de usuario inválido.',1;
 IF @id=@usuario THROW 51002,N'No cambie sus propios roles, estado o alcance desde este formulario.',1;
 IF NOT EXISTS(SELECT 1 FROM SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@usuario AND ID_UBICACION IS NULL) THROW 51003,N'La administración de usuarios requiere alcance global.',1;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @op1_lock INT;
 EXEC @op1_lock=sys.sp_getapplock @Resource='GUI_SEGURIDAD',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=5000;
 IF @op1_lock<0 THROW 51009,N'Seguridad ocupada.',1;
 -- GUI_CORREO_UNICO: dentro del bloqueo global, antes de modificar cuenta o permisos.
 SET @correo=LOWER(LTRIM(RTRIM(@correo)));
 IF LEN(@correo)<4 OR CHARINDEX(NCHAR(9),@correo)>0 OR CHARINDEX(NCHAR(10),@correo)>0 OR CHARINDEX(NCHAR(13),@correo)>0
 THROW 51002,N'Indique un correo válido.',1;
 IF EXISTS(SELECT 1 FROM SEC.USUARIO WHERE CORREO=@correo AND (@id IS NULL OR ID_USUARIO<>@id))
 THROW 51002,N'Este correo ya pertenece a otra cuenta.',1;
 IF @id IS NULL BEGIN
  IF @hash IS NULL THROW 51002,N'Contraseña requerida.',1;
  INSERT SEC.USUARIO(USERNAME,NOMBRE,CORREO,PASSWORD_HASH,ESTADO_REGISTRO) VALUES(@username,@nombre,@correo,@hash,@estado); SET @id=SCOPE_IDENTITY();
 END ELSE BEGIN
  UPDATE SEC.USUARIO SET USERNAME=@username,NOMBRE=@nombre,CORREO=@correo,PASSWORD_HASH=COALESCE(@hash,PASSWORD_HASH),VERSION_CLAVE=VERSION_CLAVE+CASE WHEN @hash IS NULL THEN 0 ELSE 1 END /* GUI_VERSION_CLAVE */,ESTADO_REGISTRO=@estado WHERE ID_USUARIO=@id;
  IF @@ROWCOUNT=0 THROW 51004,N'Usuario inexistente.',1;
 END;
 /* GUI_INVALIDAR_RECUPERACIONES */ UPDATE SEC.RECUPERACION_CLAVE SET USADO=1 WHERE ID_USUARIO=@id AND USADO=0;
 DELETE SEC.USUARIO_ROL WHERE ID_USUARIO=@id;
 INSERT SEC.USUARIO_ROL SELECT @id,x.n.value('(text())[1]','int') FROM @roles.nodes('/request/item') x(n);
 DELETE SEC.USUARIO_ALCANCE WHERE ID_USUARIO=@id;
 IF @global=1 INSERT SEC.USUARIO_ALCANCE(ID_USUARIO,ID_UBICACION) VALUES(@id,NULL);
 ELSE INSERT SEC.USUARIO_ALCANCE(ID_USUARIO,ID_UBICACION) SELECT @id,x.n.value('(text())[1]','int') FROM @alcances.nodes('/request/item') x(n);
 IF NOT EXISTS(SELECT 1 FROM SEC.USUARIO u JOIN SEC.USUARIO_ROL ur ON ur.ID_USUARIO=u.ID_USUARIO JOIN SEC.USUARIO_ALCANCE a ON a.ID_USUARIO=u.ID_USUARIO
  WHERE u.ESTADO_REGISTRO=1 AND ur.ID_ROL=1 AND a.ID_UBICACION IS NULL) THROW 51002,N'Debe conservar un administrador de recuperación con alcance global.',1;
 INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO) VALUES(@usuario,90,902,@id);
 COMMIT; SELECT @id id;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH
END;
   RETURN;
  END
  ELSE IF @tipo=2
  BEGIN
   -- Implementación de SEC.sp_Bootstrap; conserva validación, alcance y transacción.
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON; BEGIN TRAN;
 DECLARE @op2_lock INT;
 EXEC @op2_lock=sys.sp_getapplock @Resource='GUI_SEGURIDAD',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=5000;
 IF @op2_lock<0 BEGIN ROLLBACK; THROW 51009,N'Seguridad ocupada.',1; END;
 IF EXISTS(SELECT 1 FROM SEC.USUARIO) BEGIN COMMIT; RETURN; END;
 INSERT SEC.USUARIO(USERNAME,NOMBRE,CORREO,PASSWORD_HASH) VALUES(@username,@nombre,@correo,@hash);
 DECLARE @op2_id INT=SCOPE_IDENTITY();
 INSERT SEC.USUARIO_ROL VALUES(@op2_id,1); INSERT SEC.USUARIO_ALCANCE(ID_USUARIO,ID_UBICACION) VALUES(@op2_id,NULL);
 INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO,DETALLE) VALUES(@op2_id,90,902,@op2_id,N'Creación inicial del administrador');
 COMMIT;
END;
   RETURN;
  END
 END TRY
 BEGIN CATCH
  -- Propaga el error original; no confirma ni revierte la transacción del llamador.
  THROW;
 END CATCH
END;
GO

-- Compatibilidad: la implementación única está en DOC.CON_ADJUNTO.
ALTER PROCEDURE DOC.sp_Adjuntos @usuario INT,@documento INT=NULL,@activo INT=NULL
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=DOC.CON_ADJUNTO @tipo=1,@usuario=@usuario,@documento=@documento,@activo=@activo;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en DOC.CON_ADJUNTO.
ALTER PROCEDURE DOC.sp_AdjuntoLeer @usuario INT,@id UNIQUEIDENTIFIER
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=DOC.CON_ADJUNTO @tipo=2,@usuario=@usuario,@id=@id;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en DOC.CON_FOTO.
ALTER PROCEDURE DOC.sp_ProductoFotos @usuario INT,@producto INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=DOC.CON_FOTO @tipo=1,@usuario=@usuario,@producto=@producto;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en DOC.CON_FOTO.
ALTER PROCEDURE DOC.sp_ProductoFotoLeer @usuario INT,@id UNIQUEIDENTIFIER,@miniatura BIT=1
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=DOC.CON_FOTO @tipo=2,@usuario=@usuario,@id=@id,@esMiniatura=@miniatura;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en DOC.SQL_ADJUNTO.
ALTER PROCEDURE DOC.sp_AdjuntoGuardar @usuario INT,@id UNIQUEIDENTIFIER,@documento INT=NULL,@activo INT=NULL,@nombre NVARCHAR(255),@mime VARCHAR(80),@tamano INT,@sha256 CHAR(64),@contenido VARBINARY(MAX)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=DOC.SQL_ADJUNTO @tipo=1,@usuario=@usuario,@id=@id,@documento=@documento,@activo=@activo,@nombre=@nombre,@mime=@mime,@tamano=@tamano,@sha256=@sha256,@contenido=@contenido;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en DOC.SQL_FOTO.
ALTER PROCEDURE DOC.sp_ProductoFotoGuardar @usuario INT,@producto INT,@id UNIQUEIDENTIFIER,@nombre NVARCHAR(200),
 @sha CHAR(64),@ancho INT,@alto INT,@contenido VARBINARY(MAX),@miniatura VARBINARY(MAX)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=DOC.SQL_FOTO @tipo=1,@usuario=@usuario,@producto=@producto,@id=@id,@nombre=@nombre,@sha=@sha,@ancho=@ancho,@alto=@alto,@contenido=@contenido,@miniatura=@miniatura;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en DOC.SQL_FOTO.
ALTER PROCEDURE DOC.sp_ProductoFotoCambiar @usuario INT,@producto INT,@id UNIQUEIDENTIFIER,@accion VARCHAR(10)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=DOC.SQL_FOTO @tipo=2,@usuario=@usuario,@producto=@producto,@id=@id,@accion=@accion;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_ACTIVO.
ALTER PROCEDURE INV.sp_ActivoPorQR @usuario INT,@token UNIQUEIDENTIFIER
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_ACTIVO @tipo=1,@usuario=@usuario,@token=@token;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_ACTIVO.
ALTER PROCEDURE INV.sp_Kardex_ObtenerHistorialProducto @usuario INT,@activo INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_ACTIVO @tipo=2,@usuario=@usuario,@activo=@activo;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_ACTIVO.
ALTER PROCEDURE INV.sp_Especificaciones @usuario INT,@activo INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_ACTIVO @tipo=3,@usuario=@usuario,@activo=@activo;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_ACTIVO.
ALTER PROCEDURE INV.sp_ActivoBuscar @usuario INT,@consulta NVARCHAR(200)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_ACTIVO @tipo=4,@usuario=@usuario,@consulta=@consulta;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_ACTIVO.
ALTER PROCEDURE INV.sp_ActivoEdicionObtener @usuario INT,@activo INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_ACTIVO @tipo=5,@usuario=@usuario,@activo=@activo;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_ACTIVO.
ALTER PROCEDURE INV.sp_ActivoEdicionCampos @usuario INT,@familia INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_ACTIVO @tipo=6,@usuario=@usuario,@familia=@familia;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_CATALOGO.
ALTER PROCEDURE INV.sp_Lookup @usuario INT,@tipo INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_CATALOGO @usuario=@usuario,@tipo=@tipo;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_CONFIGURACION.
ALTER PROCEDURE INV.sp_ConfiguracionGrupos @usuario INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_CONFIGURACION @tipo=1,@usuario=@usuario;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_CONFIGURACION.
ALTER PROCEDURE INV.sp_ConfiguracionListar
 @usuario INT,@codigoGrupo NVARCHAR(50)=NULL,@offset INT=0,@take INT=11
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_CONFIGURACION @tipo=2,@usuario=@usuario,@codigoGrupo=@codigoGrupo,@offset=@offset,@take=@take;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_DEPRECIACION.
ALTER PROCEDURE INV.sp_PoliticasDepreciacion @usuario INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_DEPRECIACION @tipo=1,@usuario=@usuario;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_DEPRECIACION.
-- Las consultas de depreciación usan la fecha propia de la unidad cuando se ha corregido.
ALTER PROCEDURE INV.sp_ValoracionObtener @usuario INT,@activo INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_DEPRECIACION @tipo=2,@usuario=@usuario,@activo=@activo;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_EGRESO.
ALTER PROCEDURE INV.sp_Egresos @usuario INT,@vista INT=1,@id BIGINT=NULL,@offset INT=0,@take INT=51
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_EGRESO @usuario=@usuario,@tipo=@vista,@id=@id,@offset=@offset,@take=@take;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_INGRESO.
ALTER PROCEDURE INV.sp_IngresoDetalle @usuario INT,@id INT,@vista INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_INGRESO @usuario=@usuario,@id=@id,@tipo=@vista;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_LISTADO.
ALTER PROCEDURE INV.sp_Listar @usuario INT,@modulo INT,@offset INT=0,@take INT=51
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_LISTADO @usuario=@usuario,@tipo=@modulo,@offset=@offset,@take=@take;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_PROVEEDOR.
ALTER PROCEDURE INV.sp_ProveedorPorDocumento @usuario INT,@documento NVARCHAR(30)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_PROVEEDOR @tipo=1,@usuario=@usuario,@documento=@documento;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_RESUMEN.
ALTER PROCEDURE INV.sp_Dashboard @usuario INT,@vista INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_RESUMEN @usuario=@usuario,@tipo=@vista;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.CON_SERVICIO.
ALTER PROCEDURE INV.sp_ContextoServicio
 @usuario INT,@vista INT,@id BIGINT=NULL,@clave UNIQUEIDENTIFIER=NULL
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.CON_SERVICIO @usuario=@usuario,@tipo=@vista,@id=@id,@clave=@clave;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.SQL_ACTIVO.
ALTER PROCEDURE INV.sp_ActivoEditar @usuario INT,@activo INT,@datos XML
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.SQL_ACTIVO @tipo=2,@usuario=@usuario,@activo=@activo,@datos=@datos;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.SQL_ACTIVO.
ALTER PROCEDURE INV.sp_ActivoEliminar @usuario INT,@activo INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.SQL_ACTIVO @tipo=3,@usuario=@usuario,@activo=@activo;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.SQL_ACTIVO.
ALTER PROCEDURE INV.sp_ActivoCambiarNombre
 @usuario INT,@activo INT,@nombre NVARCHAR(200),@anterior NVARCHAR(200)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.SQL_ACTIVO @tipo=4,@usuario=@usuario,@activo=@activo,@nombre=@nombre,@anterior=@anterior;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.SQL_EGRESO.
ALTER PROCEDURE INV.sp_EgresoDocumento @usuario INT,@id BIGINT,@documento INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.SQL_EGRESO @tipo=1,@usuario=@usuario,@id=@id,@documento=@documento;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.SQL_INVENTARIO.
ALTER PROCEDURE INV.sp_InventarioRegistrar @usuario INT,@datos XML
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.SQL_INVENTARIO @tipo=1,@usuario=@usuario,@datos=@datos;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.SQL_MOVIMIENTO.
ALTER PROCEDURE INV.sp_LoteMovimientoReservar @usuario INT,@clave UNIQUEIDENTIFIER,@huella CHAR(64)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.SQL_MOVIMIENTO @tipo=1,@usuario=@usuario,@clave=@clave,@huella=@huella;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.SQL_MOVIMIENTO.
ALTER PROCEDURE INV.sp_MovimientoVincularLote @usuario INT,@clave UNIQUEIDENTIFIER,@movimiento BIGINT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.SQL_MOVIMIENTO @tipo=2,@usuario=@usuario,@clave=@clave,@movimiento=@movimiento;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.SQL_REGISTRO.
ALTER PROCEDURE INV.sp_Gestionar @usuario INT,@accion INT,@datos XML,@resultadoId BIGINT=NULL OUTPUT,@devolver BIT=1
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.SQL_REGISTRO @usuario=@usuario,@tipo=@accion,@datos=@datos,@resultadoId=@resultadoId OUTPUT,@devolver=@devolver;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en INV.SQL_VALORACION.
ALTER PROCEDURE INV.sp_ValoracionInicial @usuario INT,@activo INT,@datos XML
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=INV.SQL_VALORACION @tipo=1,@usuario=@usuario,@activo=@activo,@datos=@datos;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en SEC.CON_ROL.
ALTER PROCEDURE SEC.sp_RolPermisos @usuario INT,@rol INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=SEC.CON_ROL @tipo=1,@usuario=@usuario,@rol=@rol;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en SEC.CON_USUARIO.
ALTER PROCEDURE SEC.sp_VersionClave @usuario INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=SEC.CON_USUARIO @tipo=1,@usuario=@usuario;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en SEC.CON_USUARIO.
ALTER PROCEDURE SEC.sp_Login @username NVARCHAR(80)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=SEC.CON_USUARIO @tipo=2,@username=@username;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en SEC.CON_USUARIO.
-- La sesión publica permisos efectivos: no basta con ocultar los botones.
ALTER PROCEDURE SEC.sp_Identidad @usuario INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=SEC.CON_USUARIO @tipo=3,@usuario=@usuario;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en SEC.CON_USUARIO.
ALTER PROCEDURE SEC.sp_UsuarioAsignaciones @usuario INT,@id INT,@tipo INT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=SEC.CON_USUARIO @tipo=4,@usuario=@usuario,@id=@id,@vista=@tipo;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en SEC.SQL_RECUPERACION.
ALTER PROCEDURE SEC.sp_RecuperacionSolicitar @correo NVARCHAR(150),@solicitud UNIQUEIDENTIFIER,@hash VARBINARY(32)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=SEC.SQL_RECUPERACION @tipo=1,@correo=@correo,@solicitud=@solicitud,@hash=@hash;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en SEC.SQL_RECUPERACION.
ALTER PROCEDURE SEC.sp_RecuperacionIntentar @solicitud UNIQUEIDENTIFIER,@hash VARBINARY(32)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=SEC.SQL_RECUPERACION @tipo=2,@solicitud=@solicitud,@hash=@hash;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en SEC.SQL_RECUPERACION.
ALTER PROCEDURE SEC.sp_RecuperacionCompletar @solicitud UNIQUEIDENTIFIER,@hash VARBINARY(32),@clave VARCHAR(100)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=SEC.SQL_RECUPERACION @tipo=3,@solicitud=@solicitud,@hash=@hash,@clave=@clave;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en SEC.SQL_USUARIO.
ALTER PROCEDURE SEC.sp_UsuarioGuardar @actor INT,@id INT=NULL,@username NVARCHAR(80),@nombre NVARCHAR(150),@correo NVARCHAR(150),@hash VARCHAR(100)=NULL,@estado INT=1,@roles XML,@alcances XML,@global BIT=0
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=SEC.SQL_USUARIO @tipo=1,@usuario=@actor,@id=@id,@username=@username,@nombre=@nombre,@correo=@correo,@hash=@hash,@estado=@estado,@roles=@roles,@alcances=@alcances,@global=@global;
 RETURN @retornoCompatibilidad;
END;
GO

-- Compatibilidad: la implementación única está en SEC.SQL_USUARIO.
ALTER PROCEDURE SEC.sp_Bootstrap @username NVARCHAR(80),@nombre NVARCHAR(150),@correo NVARCHAR(150),@hash VARCHAR(100)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @retornoCompatibilidad INT;
 EXEC @retornoCompatibilidad=SEC.SQL_USUARIO @tipo=2,@username=@username,@nombre=@nombre,@correo=@correo,@hash=@hash;
 RETURN @retornoCompatibilidad;
END;
GO
COMMIT TRANSACTION;
GO
