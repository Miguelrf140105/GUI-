-- Edición administrativa de una unidad. Requiere la migración 41.
-- Probar en una copia restaurada antes de aplicar en GUI_BP. No cambia códigos ni datos históricos.
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
IF OBJECT_ID('INV.ACTIVO_VALORACION','U') IS NULL THROW 51000,N'Primero aplique la migración 41.',1;
BEGIN TRAN;
IF COL_LENGTH('INV.ACTIVO','FECHA_ADQUISICION') IS NULL
 ALTER TABLE INV.ACTIVO ADD FECHA_ADQUISICION DATE NULL;
IF COL_LENGTH('INV.ACTIVO_VALORACION','VERSION_EDICION') IS NULL
 ALTER TABLE INV.ACTIVO_VALORACION ADD VERSION_EDICION ROWVERSION;
IF OBJECT_ID('INV.ACTIVO_EDICION','U') IS NULL
 CREATE TABLE INV.ACTIVO_EDICION (
  CLAVE UNIQUEIDENTIFIER PRIMARY KEY,
  ID_ACTIVO INT NOT NULL REFERENCES INV.ACTIVO(ID_ACTIVO),
  ID_USUARIO INT NOT NULL REFERENCES SEC.USUARIO(ID_USUARIO),
  MOTIVO NVARCHAR(500) NOT NULL,
  ANTES XML NOT NULL,
  DESPUES XML NOT NULL,
  SOLICITUD XML NOT NULL,
  FECHA DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
 );
GO
IF OBJECT_ID('INV.sp_ActivoEdicionObtener','P') IS NULL EXEC('CREATE PROCEDURE INV.sp_ActivoEdicionObtener AS RETURN;');
GO
ALTER PROCEDURE INV.sp_ActivoEdicionObtener @usuario INT,@activo INT AS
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
GO
IF OBJECT_ID('INV.sp_ActivoEdicionCampos','P') IS NULL EXEC('CREATE PROCEDURE INV.sp_ActivoEdicionCampos AS RETURN;');
GO
ALTER PROCEDURE INV.sp_ActivoEdicionCampos @usuario INT,@familia INT AS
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
GO
IF OBJECT_ID('INV.sp_ActivoEditar','P') IS NULL EXEC('CREATE PROCEDURE INV.sp_ActivoEditar AS RETURN;');
GO
ALTER PROCEDURE INV.sp_ActivoEditar @usuario INT,@activo INT,@datos XML AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnTienePermiso(@usuario,302)=0 OR SEC.fnTienePermiso(@usuario,504)=0
  THROW 51003,N'No tienes acceso a la edición de equipos.',1;
 DECLARE @clave UNIQUEIDENTIFIER=TRY_CAST(@datos.value('(/request/editKey/text())[1]','nvarchar(50)') AS UNIQUEIDENTIFIER),
  @versionTexto VARCHAR(20)=@datos.value('(/request/expectedVersion/text())[1]','varchar(20)'),
  @valorVersionTexto VARCHAR(20)=NULLIF(@datos.value('(/request/expectedValuationVersion/text())[1]','varchar(20)'),''),
  @nombre NVARCHAR(200)=LTRIM(RTRIM(@datos.value('(/request/name/text())[1]','nvarchar(200)'))),
  @marca NVARCHAR(80)=NULLIF(LTRIM(RTRIM(@datos.value('(/request/brand/text())[1]','nvarchar(80)'))),N''),
  @modelo NVARCHAR(80)=NULLIF(LTRIM(RTRIM(@datos.value('(/request/model/text())[1]','nvarchar(80)'))),N''),
  @serie NVARCHAR(100)=NULLIF(LTRIM(RTRIM(@datos.value('(/request/serial/text())[1]','nvarchar(100)'))),N''),
  @familia INT=TRY_CAST(@datos.value('(/request/familyId/text())[1]','nvarchar(20)') AS INT),
  @ubicacion INT=TRY_CAST(NULLIF(@datos.value('(/request/locationId/text())[1]','nvarchar(20)'),N'') AS INT),
  @responsable INT=TRY_CAST(NULLIF(@datos.value('(/request/responsibleId/text())[1]','nvarchar(20)'),N'') AS INT),
  @estado INT=TRY_CAST(@datos.value('(/request/stateId/text())[1]','nvarchar(20)') AS INT),
  @adquisicion DATE=TRY_CAST(@datos.value('(/request/acquisitionDate/text())[1]','nvarchar(30)') AS DATE),
  @motivo NVARCHAR(500)=LTRIM(RTRIM(@datos.value('(/request/reason/text())[1]','nvarchar(500)'))),
  @version VARBINARY(8),@versionValor VARBINARY(8),@actual VARBINARY(8),@actualValor VARBINARY(8),
  @producto INT,@productoAnterior INT,@familiaAnterior INT,@marcaAnterior NVARCHAR(80),@modeloAnterior NVARCHAR(80),
  @serieAnterior NVARCHAR(200),@ubicacionAnterior INT,@estadoAnterior INT,
  @antes XML,@despues XML,@lock INT,@recurso NVARCHAR(255);
 SET @version=TRY_CONVERT(VARBINARY(8),@versionTexto,2);
 SET @versionValor=TRY_CONVERT(VARBINARY(8),@valorVersionTexto,2);
 IF @clave IS NULL OR LEN(@versionTexto)<>16 OR @version IS NULL
  OR (@valorVersionTexto IS NOT NULL AND (LEN(@valorVersionTexto)<>16 OR @versionValor IS NULL))
  OR NULLIF(@nombre,N'') IS NULL OR NULLIF(@motivo,N'') IS NULL OR @familia IS NULL
  OR @estado IS NULL OR @adquisicion IS NULL OR @datos.exist('/request/specifications')=0
  THROW 51002,N'Completa los datos del equipo y el motivo del cambio.',1;
 -- El código y el QR nunca se aceptan como datos editables, ni siquiera desde un cliente modificado.
 IF @datos.exist('/request/code')=1 OR @datos.exist('/request/token')=1 OR @datos.exist('/request/id')=1
  THROW 51002,N'El código patrimonial y la identidad del equipo se conservan.',1;
 DECLARE @spec TABLE(id INT NOT NULL PRIMARY KEY,valor NVARCHAR(500) NOT NULL);
 IF EXISTS(SELECT id FROM (SELECT n.value('(id/text())[1]','int') id FROM @datos.nodes('/request/specifications/item') x(n)) specs
  GROUP BY id HAVING COUNT(*)>1)
  THROW 51002,N'No repitas características.',1;
 INSERT @spec SELECT n.value('(id/text())[1]','int'),LTRIM(RTRIM(n.value('(value/text())[1]','nvarchar(500)')))
 FROM @datos.nodes('/request/specifications/item') x(n);
 IF EXISTS(SELECT 1 FROM @spec WHERE valor=N'') THROW 51002,N'Completa las características indicadas.',1;
 BEGIN TRY
  BEGIN TRAN;
  -- Las altas/revocaciones de seguridad usan el mismo recurso con bloqueo exclusivo.
  EXEC @lock=sys.sp_getapplock @Resource=N'GUI_SEGURIDAD',@LockMode='Shared',@LockOwner='Transaction',@LockTimeout=10000;
  IF @lock<0 THROW 51009,N'Los permisos se están actualizando. Inténtalo de nuevo.',1;
  IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnTienePermiso(@usuario,302)=0 OR SEC.fnTienePermiso(@usuario,504)=0
   THROW 51003,N'No tienes acceso a la edición de equipos.',1;
  SET @recurso=N'ACTIVO_EDICION:'+CONVERT(NVARCHAR(20),@activo);
  EXEC @lock=sys.sp_getapplock @Resource=@recurso,@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000;
  IF @lock<0 THROW 51009,N'El equipo se está actualizando. Inténtalo de nuevo.',1;
  SELECT @actual=a.VERSION,@producto=a.ID_ITEM,@familiaAnterior=i.ID_FAMILIA,@marcaAnterior=i.MARCA,
   @modeloAnterior=i.MODELO,@serieAnterior=a.NUMERO_SERIE,@ubicacionAnterior=a.ID_UBICACION_ACTUAL,@estadoAnterior=a.ESTADO_REGISTRO
  FROM INV.ACTIVO a WITH(UPDLOCK,HOLDLOCK) JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM
  WHERE a.ID_ACTIVO=@activo AND a.ESTADO_REGISTRO<>2 AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1;
  IF @actual IS NULL THROW 51003,N'No encontramos el equipo dentro de tu acceso.',1;
  SET @productoAnterior=@producto;
  IF EXISTS(SELECT 1 FROM INV.ACTIVO_EDICION WHERE CLAVE=@clave) BEGIN
   IF NOT EXISTS(SELECT 1 FROM INV.ACTIVO_EDICION WHERE CLAVE=@clave AND ID_ACTIVO=@activo AND ID_USUARIO=@usuario
    AND CONVERT(NVARCHAR(MAX),SOLICITUD)=CONVERT(NVARCHAR(MAX),@datos))
    THROW 51009,N'Este intento corresponde a otra actualización.',1;
   COMMIT; RETURN;
  END;
  SELECT @actualValor=VERSION_EDICION FROM INV.ACTIVO_VALORACION WITH(UPDLOCK,HOLDLOCK) WHERE ID_ACTIVO=@activo;
  IF @actual<>@version OR (@actualValor IS NULL AND @versionValor IS NOT NULL)
   OR (@actualValor IS NOT NULL AND (@versionValor IS NULL OR @actualValor<>@versionValor))
   THROW 51009,N'Los datos cambiaron en otra sesión. Recarga la ficha antes de guardar.',1;
  -- Nunca sustituye solicitud, autorización, despacho ni recepción de movimientos.
  IF @estado<>@estadoAnterior OR ISNULL(@ubicacion,-1)<>ISNULL(@ubicacionAnterior,-1)
   THROW 51002,N'Para cambiar la ubicación o el estado, registra un movimiento del equipo.',1;
  IF @responsable IS NOT NULL AND NOT EXISTS(SELECT 1 FROM SEC.USUARIO WHERE ID_USUARIO=@responsable AND ESTADO_REGISTRO=1)
   THROW 51002,N'Selecciona un responsable activo.',1;
  IF NOT EXISTS(SELECT 1 FROM INV.FAMILIA_PRODUCTO WHERE ID_FAMILIA=@familia AND ESTADO_REGISTRO=1)
   THROW 51002,N'Selecciona un tipo de equipo disponible.',1;
  IF ISNULL(@serie,N'')<>ISNULL(@serieAnterior,N'') AND @serie IS NOT NULL
   AND EXISTS(SELECT 1 FROM INV.ACTIVO WITH(UPDLOCK,HOLDLOCK) WHERE NUMERO_SERIE=@serie AND ID_ACTIVO<>@activo AND ESTADO_REGISTRO<>2)
   THROW 51009,N'Ya existe otro equipo con esa serie.',1;
  IF EXISTS(SELECT 1 FROM @spec s WHERE NOT EXISTS(SELECT 1 FROM INV.FAMILIA_ESPECIFICACION f WHERE f.ID_FAMILIA=@familia AND f.ID_ESPECIFICACION=s.id)
   AND NOT(@familia=@familiaAnterior AND EXISTS(SELECT 1 FROM INV.ACTIVO_ESPECIFICACION a WHERE a.ID_ACTIVO=@activo AND a.ID_ESPECIFICACION=s.id)))
   THROW 51002,N'Las características no corresponden al tipo seleccionado.',1;
  IF EXISTS(SELECT 1 FROM INV.FAMILIA_ESPECIFICACION f WHERE f.ID_FAMILIA=@familia AND f.OBLIGATORIO=1
   AND NOT EXISTS(SELECT 1 FROM @spec s WHERE s.id=f.ID_ESPECIFICACION))
   THROW 51002,N'Completa las características obligatorias.',1;
  IF EXISTS(SELECT 1 FROM @spec s JOIN INV.ESPECIFICACION_TECNICA e ON e.ID_ESPECIFICACION=s.id
   WHERE (e.TIPO_DATO=2 AND TRY_CAST(s.valor AS DECIMAL(38,10)) IS NULL)
    OR (e.TIPO_DATO=3 AND s.valor NOT IN(N'0',N'1')) OR (e.TIPO_DATO=4 AND TRY_CAST(s.valor AS DATE) IS NULL))
   THROW 51002,N'Revisa el formato de las características.',1;
  SET @antes=(SELECT a.*,i.MARCA,i.MODELO,i.ID_FAMILIA,
   (SELECT s.ID_ESPECIFICACION id,s.VALOR_TEXTO value FROM INV.ACTIVO_ESPECIFICACION s WHERE s.ID_ACTIVO=@activo ORDER BY s.ID_ESPECIFICACION FOR XML PATH('item'),ROOT('specifications'),TYPE),
   (SELECT v.* FROM INV.ACTIVO_VALORACION v WHERE v.ID_ACTIVO=@activo FOR XML PATH('valuation'),BINARY BASE64,TYPE)
   FROM INV.ACTIVO a JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM WHERE a.ID_ACTIVO=@activo FOR XML PATH('asset'),BINARY BASE64,TYPE);
  -- Crear una referencia propia impide heredar fotos de referencias ajenas al alcance.
  IF @familia<>@familiaAnterior OR ISNULL(@marca,N'')<>ISNULL(@marcaAnterior,N'') OR ISNULL(@modelo,N'')<>ISNULL(@modeloAnterior,N'') BEGIN
    INSERT INV.ITEM(DESCRIPCION,MARCA,MODELO,ID_FAMILIA,CREACION_USUARIO) VALUES(@nombre,@marca,@modelo,@familia,@usuario);
    SET @producto=SCOPE_IDENTITY();
    -- Conservar la galería al crear una referencia corregida, sin tocar fotos de otras unidades.
    IF EXISTS(SELECT 1 FROM DOC.FOTO_PRODUCTO f WHERE f.ID_ITEM=@productoAnterior AND f.ESTADO_REGISTRO=1
     AND NOT EXISTS(SELECT 1 FROM GUI_BF.dbo.FOTO_PRODUCTO_BINARIO b WHERE b.ID_FOTO=f.ID_FOTO))
     THROW 51002,N'No pudimos conservar una foto del equipo. Revisa sus archivos antes de guardar.',1;
    DECLARE @fotos TABLE(origen UNIQUEIDENTIFIER PRIMARY KEY,destino UNIQUEIDENTIFIER NOT NULL);
    INSERT @fotos SELECT ID_FOTO,NEWID() FROM DOC.FOTO_PRODUCTO WHERE ID_ITEM=@productoAnterior AND ESTADO_REGISTRO=1;
    INSERT GUI_BF.dbo.FOTO_PRODUCTO_BINARIO(ID_FOTO,CONTENIDO,MINIATURA,FECHA)
     SELECT m.destino,b.CONTENIDO,b.MINIATURA,SYSUTCDATETIME() FROM @fotos m
     JOIN GUI_BF.dbo.FOTO_PRODUCTO_BINARIO b ON b.ID_FOTO=m.origen;
    INSERT DOC.FOTO_PRODUCTO(ID_FOTO,ID_ITEM,ID_USUARIO,NOMBRE,SHA256,TAMANO,TAMANO_MINIATURA,ANCHO,ALTO,PRINCIPAL,ESTADO_REGISTRO,FECHA)
     SELECT m.destino,@producto,@usuario,f.NOMBRE,f.SHA256,f.TAMANO,f.TAMANO_MINIATURA,f.ANCHO,f.ALTO,f.PRINCIPAL,1,SYSUTCDATETIME()
     FROM @fotos m JOIN DOC.FOTO_PRODUCTO f ON f.ID_FOTO=m.origen;
  END;
  UPDATE INV.ACTIVO SET NOMBRE_PRODUCTO=@nombre,ID_ITEM=@producto,NUMERO_SERIE=@serie,
   ID_RESPONSABLE=@responsable,FECHA_ADQUISICION=@adquisicion
   WHERE ID_ACTIVO=@activo;
  DELETE INV.ACTIVO_ESPECIFICACION WHERE ID_ACTIVO=@activo;
  INSERT INV.ACTIVO_ESPECIFICACION(ID_ACTIVO,ID_ESPECIFICACION,VALOR_TEXTO) SELECT @activo,id,valor FROM @spec;
  IF @datos.exist('/request/valuation')=1 BEGIN
   DECLARE @categoria INT=TRY_CAST(@datos.value('(/request/valuation/accountingCategoryId/text())[1]','nvarchar(20)') AS INT),
    @precio DECIMAL(18,2)=TRY_CAST(@datos.value('(/request/valuation/unitPrice/text())[1]','nvarchar(50)') AS DECIMAL(18,2)),
    @residual DECIMAL(18,2)=TRY_CAST(@datos.value('(/request/valuation/residualValue/text())[1]','nvarchar(50)') AS DECIMAL(18,2)),
    @deprecia BIT=TRY_CAST(@datos.value('(/request/valuation/depreciable/text())[1]','varchar(8)') AS BIT),
    @meses INT=TRY_CAST(NULLIF(@datos.value('(/request/valuation/usefulLifeMonths/text())[1]','nvarchar(20)'),N'') AS INT),
    @fechaTexto NVARCHAR(30)=NULLIF(@datos.value('(/request/valuation/availableForUseDate/text())[1]','nvarchar(30)'),N''),@fechaUso DATE;
   SET @fechaUso=TRY_CAST(@fechaTexto AS DATE);
   IF @precio IS NULL OR @precio NOT BETWEEN 0 AND 999999999999.99 OR @residual IS NULL OR @residual NOT BETWEEN 0 AND @precio
    OR @deprecia IS NULL OR (@deprecia=1 AND (@meses IS NULL OR @meses NOT BETWEEN 1 AND 1200))
    OR (@deprecia=0 AND @meses IS NOT NULL) OR (@fechaTexto IS NOT NULL AND @fechaUso IS NULL) OR @fechaUso<@adquisicion
    THROW 51002,N'Revisa precio, residual, vida útil y fecha de puesta en uso.',1;
   IF NOT EXISTS(SELECT 1 FROM INV.POLITICA_DEPRECIACION WHERE ID_CATEGORIA=@categoria)
    THROW 51002,N'Selecciona una categoría contable.',1;
   IF @actualValor IS NULL
    INSERT INV.ACTIVO_VALORACION(ID_ACTIVO,ID_CATEGORIA,CATEGORIA,CUENTA,REVISION,PRECIO,RESIDUAL,DEPRECIABLE,VIDA_MESES,FECHA_USO,ID_USUARIO)
    SELECT @activo,ID_CATEGORIA,NOMBRE,CUENTA,REVISION,@precio,@residual,@deprecia,@meses,@fechaUso,@usuario
    FROM INV.POLITICA_DEPRECIACION WHERE ID_CATEGORIA=@categoria;
   ELSE
    UPDATE v SET ID_CATEGORIA=p.ID_CATEGORIA,
     CATEGORIA=CASE WHEN v.ID_CATEGORIA=p.ID_CATEGORIA THEN v.CATEGORIA ELSE p.NOMBRE END,
     CUENTA=CASE WHEN v.ID_CATEGORIA=p.ID_CATEGORIA THEN v.CUENTA ELSE p.CUENTA END,
     REVISION=CASE WHEN v.ID_CATEGORIA=p.ID_CATEGORIA THEN v.REVISION ELSE p.REVISION END,
     PRECIO=@precio,RESIDUAL=@residual,DEPRECIABLE=@deprecia,VIDA_MESES=@meses,FECHA_USO=@fechaUso,ID_USUARIO=@usuario,FECHA_REGISTRO=SYSUTCDATETIME()
    FROM INV.ACTIVO_VALORACION v JOIN INV.POLITICA_DEPRECIACION p ON p.ID_CATEGORIA=@categoria WHERE v.ID_ACTIVO=@activo;
  END ELSE IF @actualValor IS NOT NULL THROW 51002,N'La valoración existente debe conservarse o corregirse, no borrarse.',1;
  -- La ficha no crea eventos operativos: el Kardex pertenece a Movimientos.
  SET @despues=(SELECT a.*,i.MARCA,i.MODELO,i.ID_FAMILIA,
   (SELECT s.ID_ESPECIFICACION id,s.VALOR_TEXTO value FROM INV.ACTIVO_ESPECIFICACION s WHERE s.ID_ACTIVO=@activo ORDER BY s.ID_ESPECIFICACION FOR XML PATH('item'),ROOT('specifications'),TYPE),
   (SELECT v.* FROM INV.ACTIVO_VALORACION v WHERE v.ID_ACTIVO=@activo FOR XML PATH('valuation'),BINARY BASE64,TYPE)
   FROM INV.ACTIVO a JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM WHERE a.ID_ACTIVO=@activo FOR XML PATH('asset'),BINARY BASE64,TYPE);
  INSERT INV.ACTIVO_EDICION(CLAVE,ID_ACTIVO,ID_USUARIO,MOTIVO,ANTES,DESPUES,SOLICITUD)
   VALUES(@clave,@activo,@usuario,@motivo,@antes,@despues,@datos);
  INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO,DETALLE)
   VALUES(@usuario,30,2,@activo,LEFT(N'Ficha actualizada: '+@motivo,500));
  COMMIT;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
-- Las consultas de depreciación usan la fecha propia de la unidad cuando se ha corregido.
ALTER PROCEDURE INV.sp_ValoracionObtener @usuario INT,@activo INT AS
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
GO
IF OBJECT_ID('INV.tr_ActivoEdicionInmutable','TR') IS NULL
 EXEC('CREATE TRIGGER INV.tr_ActivoEdicionInmutable ON INV.ACTIVO_EDICION INSTEAD OF UPDATE,DELETE AS BEGIN SET NOCOUNT ON; THROW 51003,N''El historial de correcciones no se modifica.'',1; END;');
GO
COMMIT;
GO
