-- Precio por unidad y políticas contables de depreciación en PEN (SQL Server 2014).
-- Ejecutar con sqlcmd -b sobre una copia restaurada antes de aplicar a GUI_BP.
-- No asigna precios ni fechas a activos históricos. No crea asientos ni revaluaciones.
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;
GO
IF OBJECT_ID('INV.POLITICA_DEPRECIACION','U') IS NULL
CREATE TABLE INV.POLITICA_DEPRECIACION (
 ID_CATEGORIA INT IDENTITY PRIMARY KEY,
 NOMBRE NVARCHAR(120) NOT NULL,
 CUENTA VARCHAR(12) NOT NULL,
 DEPRECIABLE BIT NOT NULL,
 VIDA_MESES INT NULL,
 RESIDUAL_PORCENTAJE DECIMAL(5,2) NOT NULL,
 REVISION INT NOT NULL DEFAULT 1,
 MOTIVO NVARCHAR(300) NOT NULL,
 CONSTRAINT CK_POLITICA_VIDA CHECK ((DEPRECIABLE=1 AND VIDA_MESES BETWEEN 1 AND 1200 AND VIDA_MESES IS NOT NULL) OR (DEPRECIABLE=0 AND VIDA_MESES IS NULL)),
 CONSTRAINT CK_POLITICA_RESIDUAL CHECK (RESIDUAL_PORCENTAJE BETWEEN 0 AND 100),
 CONSTRAINT UQ_POLITICA_CUENTA UNIQUE(CUENTA)
);
IF OBJECT_ID('INV.ACTIVO_VALORACION','U') IS NULL
CREATE TABLE INV.ACTIVO_VALORACION (
 ID_ACTIVO INT PRIMARY KEY REFERENCES INV.ACTIVO(ID_ACTIVO),
 ID_CATEGORIA INT NOT NULL REFERENCES INV.POLITICA_DEPRECIACION(ID_CATEGORIA),
 CATEGORIA NVARCHAR(120) NOT NULL,
 CUENTA VARCHAR(12) NOT NULL,
 REVISION INT NOT NULL,
 PRECIO DECIMAL(18,2) NOT NULL,
 RESIDUAL DECIMAL(18,2) NOT NULL,
 DEPRECIABLE BIT NOT NULL,
 VIDA_MESES INT NULL,
 FECHA_USO DATE NULL,
 ID_USUARIO INT NOT NULL REFERENCES SEC.USUARIO(ID_USUARIO),
 FECHA_REGISTRO DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
 CONSTRAINT CK_VALORACION_PRECIO CHECK (PRECIO BETWEEN 0 AND 999999999999.99 AND RESIDUAL BETWEEN 0 AND PRECIO),
 CONSTRAINT CK_VALORACION_VIDA CHECK ((DEPRECIABLE=1 AND VIDA_MESES BETWEEN 1 AND 1200 AND VIDA_MESES IS NOT NULL) OR (DEPRECIABLE=0 AND VIDA_MESES IS NULL))
);
-- Tasas verificadas en O14, O27, O54, O78 y O96 del control UNID 2026.
-- Su fórmula no resta residual: se inicia en 0%, ajustable por Contabilidad antes de valorar.
-- Vehículos y activos por recibir no tienen tasa: no se inventa una política para esos rubros.
IF NOT EXISTS(SELECT 1 FROM INV.POLITICA_DEPRECIACION)
INSERT INV.POLITICA_DEPRECIACION(NOMBRE,CUENTA,DEPRECIABLE,VIDA_MESES,RESIDUAL_PORCENTAJE,MOTIVO) VALUES
 (N'Terrenos','331111',0,NULL,0,N'Control UNID 2026: rubro sin depreciación.'),
 (N'Edificaciones e instalaciones','332111',1,240,0,N'Control UNID 2026, O14: 5% anual.'),
 (N'Maquinaria y equipos de explotación','333111',1,120,0,N'Control UNID 2026, O27: 10% anual.'),
 (N'Muebles y enseres','335111',1,120,0,N'Control UNID 2026, O54: 10% anual.'),
 (N'Equipos de cómputo','336111',1,48,0,N'Control UNID 2026, O78: 25% anual.'),
 (N'Otros equipos','336911',1,120,0,N'Control UNID 2026, O96: 10% anual.');
GO
IF OBJECT_ID('INV.sp_PoliticasDepreciacion','P') IS NULL EXEC('CREATE PROCEDURE INV.sp_PoliticasDepreciacion AS RETURN;');
GO
ALTER PROCEDURE INV.sp_PoliticasDepreciacion @usuario INT AS
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 AND SEC.fnTienePermiso(@usuario,1101)=0
  THROW 51003,N'Permiso insuficiente.',1;
 SELECT ID_CATEGORIA categoryId,NOMBRE name,CUENTA accountCode,DEPRECIABLE depreciable,
  VIDA_MESES usefulLifeMonths,RESIDUAL_PORCENTAJE residualPercent,REVISION expectedVersion,MOTIVO reason,
  CASE WHEN DEPRECIABLE=1 THEN CAST(1200.0/VIDA_MESES AS DECIMAL(10,4)) ELSE 0 END annualRate
 FROM INV.POLITICA_DEPRECIACION ORDER BY CUENTA;
END;
GO
IF OBJECT_ID('INV.sp_PoliticaDepreciacionGuardar','P') IS NULL EXEC('CREATE PROCEDURE INV.sp_PoliticaDepreciacionGuardar AS RETURN;');
GO
ALTER PROCEDURE INV.sp_PoliticaDepreciacionGuardar @usuario INT,@datos XML AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF SEC.fnTienePermiso(@usuario,1101)=0 OR SEC.fnTienePermiso(@usuario,1102)=0
  THROW 51003,N'Permiso insuficiente para configurar depreciación.',1;
 DECLARE @id INT=TRY_CAST(NULLIF(@datos.value('(/request/categoryId/text())[1]','nvarchar(20)'),N'') AS INT),
  @nombre NVARCHAR(120)=LTRIM(RTRIM(@datos.value('(/request/name/text())[1]','nvarchar(120)'))),
  @cuenta VARCHAR(12)=@datos.value('(/request/accountCode/text())[1]','varchar(12)'),
  @deprecia BIT=TRY_CAST(@datos.value('(/request/depreciable/text())[1]','varchar(8)') AS BIT),
  @meses INT=TRY_CAST(NULLIF(@datos.value('(/request/usefulLifeMonths/text())[1]','nvarchar(20)'),N'') AS INT),
  @residual DECIMAL(5,2)=TRY_CAST(@datos.value('(/request/residualPercent/text())[1]','nvarchar(30)') AS DECIMAL(5,2)),
  @revision INT=TRY_CAST(@datos.value('(/request/expectedVersion/text())[1]','nvarchar(20)') AS INT),
  @motivo NVARCHAR(300)=LTRIM(RTRIM(@datos.value('(/request/reason/text())[1]','nvarchar(300)')));
 IF NULLIF(@nombre,N'') IS NULL OR NULLIF(@motivo,N'') IS NULL OR LEN(@cuenta) NOT BETWEEN 3 AND 12
  OR @cuenta LIKE '%[^0-9]%' OR @deprecia IS NULL OR @residual IS NULL OR @residual NOT BETWEEN 0 AND 100
  OR @revision IS NULL OR @revision<0
  OR (@deprecia=1 AND (@meses IS NULL OR @meses NOT BETWEEN 1 AND 1200)) OR (@deprecia=0 AND @meses IS NOT NULL)
  THROW 51002,N'Revise cuenta, vida útil, residual y motivo de la política.',1;
 BEGIN TRY
  BEGIN TRAN;
  IF @id IS NULL BEGIN
   IF @revision<>0 THROW 51009,N'Revisión inválida para una política nueva.',1;
   INSERT INV.POLITICA_DEPRECIACION(NOMBRE,CUENTA,DEPRECIABLE,VIDA_MESES,RESIDUAL_PORCENTAJE,MOTIVO)
    VALUES(@nombre,@cuenta,@deprecia,@meses,@residual,@motivo);
   SET @id=SCOPE_IDENTITY();
  END ELSE BEGIN
   -- Concurrencia optimista: no sobrescribir lo que otro contador acaba de cambiar.
   UPDATE INV.POLITICA_DEPRECIACION SET NOMBRE=@nombre,CUENTA=@cuenta,DEPRECIABLE=@deprecia,VIDA_MESES=@meses,
    RESIDUAL_PORCENTAJE=@residual,REVISION=REVISION+1,MOTIVO=@motivo
    WHERE ID_CATEGORIA=@id AND REVISION=@revision;
   IF @@ROWCOUNT=0 THROW 51009,N'La política cambió. Recargue antes de guardar.',1;
  END;
  INSERT AUD.EVENTO(ID_USUARIO,MODULO,ACCION,ID_REGISTRO,DETALLE)
   VALUES(@usuario,110,2,@id,LEFT(CONVERT(NVARCHAR(MAX),@datos),500));
  COMMIT;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
IF OBJECT_ID('INV.sp_ValoracionObtener','P') IS NULL EXEC('CREATE PROCEDURE INV.sp_ValoracionObtener AS RETURN;');
GO
ALTER PROCEDURE INV.sp_ValoracionObtener @usuario INT,@activo INT AS
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnPuedeActivo(@usuario,@activo)=0
  THROW 51003,N'Activo inexistente o fuera de su alcance.',1;
 SELECT v.ID_CATEGORIA accountingCategoryId,v.CATEGORIA accountingCategory,v.CUENTA accountCode,
  v.REVISION policyVersion,v.PRECIO unitPrice,v.RESIDUAL residualValue,v.DEPRECIABLE depreciable,
  v.VIDA_MESES usefulLifeMonths,v.FECHA_USO availableForUseDate,'PEN' currency,
  (SELECT o.FECHA FROM INV.ACTIVO a JOIN INV.OPERACION_DETALLE d ON d.ID_DETALLE=a.ID_DETALLE_INGRESO
   JOIN INV.OPERACION o ON o.ID_OPERACION=d.ID_OPERACION WHERE a.ID_ACTIVO=v.ID_ACTIVO) acquisitionDate,
  (SELECT MIN(CONVERT(DATE,e.FECHA)) FROM INV.MOVIMIENTO m JOIN INV.EGRESO e ON e.ID_EGRESO=m.ID_EGRESO
   WHERE m.ID_ACTIVO=v.ID_ACTIVO) disposalDate
 FROM INV.ACTIVO_VALORACION v WHERE v.ID_ACTIVO=@activo;
END;
GO
IF OBJECT_ID('INV.sp_ValoracionInicial','P') IS NULL EXEC('CREATE PROCEDURE INV.sp_ValoracionInicial AS RETURN;');
GO
ALTER PROCEDURE INV.sp_ValoracionInicial @usuario INT,@activo INT,@datos XML AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF SEC.fnTienePermiso(@usuario,301)=0 OR SEC.fnTienePermiso(@usuario,302)=0 OR SEC.fnTienePermiso(@usuario,504)=0
  THROW 51003,N'Permiso insuficiente para valorar activos existentes.',1;
 DECLARE @precio DECIMAL(18,2)=TRY_CAST(@datos.value('(/request/unitPrice/text())[1]','nvarchar(50)') AS DECIMAL(18,2)),
  @categoria INT=TRY_CAST(@datos.value('(/request/accountingCategoryId/text())[1]','nvarchar(20)') AS INT),
  @fechaTexto NVARCHAR(30)=NULLIF(@datos.value('(/request/availableForUseDate/text())[1]','nvarchar(30)'),N''),
  @fecha DATE;
 SET @fecha=TRY_CAST(@fechaTexto AS DATE);
 IF @precio IS NULL OR @precio NOT BETWEEN 0 AND 999999999999.99 OR (@fechaTexto IS NOT NULL AND @fecha IS NULL)
  THROW 51002,N'Precio o fecha de puesta en uso inválidos.',1;
 BEGIN TRY
  BEGIN TRAN;
  IF NOT EXISTS(SELECT 1 FROM INV.ACTIVO WITH(UPDLOCK,HOLDLOCK) WHERE ID_ACTIVO=@activo
   AND ESTADO_REGISTRO IN(10,11) AND SEC.fnPuedeActivo(@usuario,ID_ACTIVO)=1)
   THROW 51003,N'Activo fuera de alcance o con salida/anulación definitiva.',1;
  IF EXISTS(SELECT 1 FROM INV.ACTIVO_VALORACION WHERE ID_ACTIVO=@activo) BEGIN
   -- Solo permite completar una fecha pendiente; no altera costo ni política ya registrados.
   UPDATE INV.ACTIVO_VALORACION SET FECHA_USO=@fecha WHERE ID_ACTIVO=@activo AND FECHA_USO IS NULL
    AND PRECIO=@precio AND ID_CATEGORIA=@categoria AND @fecha IS NOT NULL;
   IF @@ROWCOUNT=0 THROW 51009,N'La valoración ya existe. Solo puede completar una fecha de uso pendiente.',1;
  END ELSE BEGIN
   INSERT INV.ACTIVO_VALORACION(ID_ACTIVO,ID_CATEGORIA,CATEGORIA,CUENTA,REVISION,PRECIO,RESIDUAL,DEPRECIABLE,VIDA_MESES,FECHA_USO,ID_USUARIO)
    SELECT @activo,ID_CATEGORIA,NOMBRE,CUENTA,REVISION,@precio,ROUND(@precio*RESIDUAL_PORCENTAJE/100,2),DEPRECIABLE,VIDA_MESES,@fecha,@usuario
    FROM INV.POLITICA_DEPRECIACION WITH(HOLDLOCK) WHERE ID_CATEGORIA=@categoria;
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
GO
-- El registro original conserva permisos, idempotencia, correlativos y Kardex.
-- La inserción de la instantánea se integra en su misma transacción, más abajo.

GO
ALTER PROCEDURE INV.sp_InventarioRegistrar @usuario INT,@datos XML AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF SEC.fnTienePermiso(@usuario,302)=0 OR SEC.fnTienePermiso(@usuario,1402)=0
  THROW 51003,N'Necesita permisos para registrar inventario e ingresos.',1;
 DECLARE @clave UNIQUEIDENTIFIER=TRY_CAST(@datos.value('(/request/idempotencyKey/text())[1]','nvarchar(50)') AS UNIQUEIDENTIFIER),
  @ubicacion INT=@datos.value('(/request/locationId/text())[1]','int'),
  @tercero INT=TRY_CAST(@datos.value('(/request/institutionId/text())[1]','nvarchar(20)') AS INT),
  @responsable INT=TRY_CAST(@datos.value('(/request/responsibleId/text())[1]','nvarchar(20)') AS INT),
  @operacion BIGINT,@nuevo BIGINT,@bloqueo INT,@xml XML,@documentos XML,@lineas XML,
  @recurso NVARCHAR(255),@ordinal INT,@familia INT,@producto INT,@cantidad INT,@n INT,@detalle INT,
  @linea XML,@serie NVARCHAR(100),@especificaciones XML,@nombre NVARCHAR(200),@marca NVARCHAR(80),@modelo NVARCHAR(80);
 IF @clave IS NULL OR @datos.value('count(/request/lines/item)','int') NOT BETWEEN 1 AND 100
  THROW 51002,N'Recepción inválida.',1;
 IF NOT EXISTS(SELECT 1 FROM SEC.fnUbicaciones(@usuario) WHERE ID_UBICACION=@ubicacion)
  THROW 51003,N'Ubicación fuera de su alcance.',1;
 IF (@tercero IS NULL AND @datos.exist('/request/newInstitution')=0)
  OR (@tercero IS NOT NULL AND @datos.exist('/request/newInstitution')=1)
  THROW 51002,N'Seleccione un proveedor o registre uno nuevo.',1;
 IF @responsable IS NOT NULL AND NOT EXISTS(SELECT 1 FROM SEC.USUARIO WHERE ID_USUARIO=@responsable AND ESTADO_REGISTRO=1)
  THROW 51002,N'Responsable inexistente o inactivo.',1;

 DECLARE @filas TABLE(ordinal INT IDENTITY PRIMARY KEY,familia INT,producto INT,cantidad INT,precio DECIMAL(18,2),datos XML);
 INSERT @filas(familia,producto,cantidad,precio,datos)
 SELECT n.value('(familyId/text())[1]','int'),TRY_CAST(n.value('(productId/text())[1]','nvarchar(20)') AS INT),
  n.value('(quantity/text())[1]','int'),TRY_CAST(NULLIF(n.value('(unitPrice/text())[1]','nvarchar(50)'),N'') AS DECIMAL(18,2)),n.query('.')
 FROM @datos.nodes('/request/lines/item') x(n);
 IF EXISTS(SELECT 1 FROM @filas WHERE cantidad NOT BETWEEN 1 AND 1000 OR precio<0)
  OR (SELECT SUM(cantidad) FROM @filas)>1000 THROW 51002,N'Registre entre 1 y 1000 unidades por recepción.',1;
 IF EXISTS(SELECT 1 FROM @filas WHERE datos.value('count(/item/serials/item)','int') NOT IN(0,cantidad))
  THROW 51002,N'Indique una serie por unidad o deje la lista vacía.',1;
 IF EXISTS(SELECT serie FROM (SELECT LTRIM(RTRIM(s.n.value('(text())[1]','nvarchar(100)'))) serie
  FROM @filas f CROSS APPLY f.datos.nodes('/item/serials/item') s(n)) series
  WHERE NULLIF(serie,N'') IS NOT NULL GROUP BY serie HAVING COUNT(*)>1)
  THROW 51002,N'No repita números de serie.',1;
 BEGIN TRY
  BEGIN TRAN;
  SET @recurso=N'INVENTARIO:'+CONVERT(NVARCHAR(36),@clave);
  EXEC @bloqueo=sys.sp_getapplock @Resource=@recurso,@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000;
  IF @bloqueo<0 THROW 51009,N'La recepción se está procesando; reintente.',1;
  IF EXISTS(SELECT 1 FROM INV.REGISTRO_LOTE WHERE CLAVE=@clave) BEGIN
   -- GUI_REINTENTO_ANULADO
   IF EXISTS(SELECT 1 FROM INV.REGISTRO_LOTE l JOIN INV.OPERACION o ON o.ID_OPERACION=l.ID_OPERACION WHERE l.CLAVE=@clave AND o.ESTADO_REGISTRO=2)
    THROW 51009,N'El ingreso de esta petición fue anulado; no se puede reactivar mediante un reintento.',1;
   IF NOT EXISTS(SELECT 1 FROM INV.REGISTRO_LOTE WHERE CLAVE=@clave AND ID_USUARIO=@usuario
    AND ID_OPERACION IS NOT NULL AND CONVERT(NVARCHAR(MAX),DATOS)=CONVERT(NVARCHAR(MAX),@datos))
    THROW 51009,N'La clave ya pertenece a otra solicitud.',1;
  END ELSE BEGIN
   INSERT INV.REGISTRO_LOTE(CLAVE,ID_USUARIO,DATOS) VALUES(@clave,@usuario,@datos);
   IF @tercero IS NULL BEGIN
    IF @datos.exist('/request/newInstitution/id')=1
     OR @datos.value('(/request/newInstitution/stateId/text())[1]','nvarchar(20)') NOT IN(N'',N'1')
     THROW 51002,N'El proveedor nuevo debe estar activo y sin ID previo.',1;
    SET @xml=(SELECT @datos.query('/request/newInstitution/*') FOR XML PATH('request'),TYPE);
    EXEC INV.sp_Gestionar @usuario,703,@xml,@nuevo OUTPUT,0;
    SET @tercero=CONVERT(INT,@nuevo);
   END;
   -- Orden estable de tipos: dos recepciones mixtas bloquean sus contadores en el mismo orden.
   DECLARE modelos CURSOR LOCAL FAST_FORWARD FOR SELECT ordinal,familia,producto,datos FROM @filas ORDER BY familia,ordinal;
   OPEN modelos; FETCH NEXT FROM modelos INTO @ordinal,@familia,@producto,@linea;
   WHILE @@FETCH_STATUS=0 BEGIN
    IF NOT EXISTS(SELECT 1 FROM INV.FAMILIA_PRODUCTO WHERE ID_FAMILIA=@familia AND ESTADO_REGISTRO=1)
     THROW 51002,N'Tipo de producto inexistente o inactivo.',1;
    IF @producto IS NULL BEGIN
     SET @nombre=NULLIF(LTRIM(RTRIM(@linea.value('(/item/name/text())[1]','nvarchar(200)'))),N'');
     SET @marca=NULLIF(LTRIM(RTRIM(@linea.value('(/item/brand/text())[1]','nvarchar(80)'))),N'');
     SET @modelo=NULLIF(LTRIM(RTRIM(@linea.value('(/item/model/text())[1]','nvarchar(80)'))),N'');
     IF @nombre IS NULL THROW 51002,N'Indique el nombre del producto.',1;
     SET @recurso=N'MODELO:'+CONVERT(NVARCHAR(20),@familia);
     EXEC @bloqueo=sys.sp_getapplock @Resource=@recurso,@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000;
     IF @bloqueo<0 THROW 51009,N'El tipo se está modificando; reintente.',1;
     -- Reutilizar la referencia evita duplicar el mismo modelo en cada compra.
     SELECT @producto=MIN(ID_ITEM) FROM INV.ITEM WHERE ID_FAMILIA=@familia AND ESTADO_REGISTRO=1
      AND DESCRIPCION=@nombre AND ISNULL(MARCA,N'')=ISNULL(@marca,N'') AND ISNULL(MODELO,N'')=ISNULL(@modelo,N'');
     IF @producto IS NULL BEGIN
      SET @xml=(SELECT @nombre name,@marca brand,@modelo model,@familia familyId FOR XML PATH('request'),TYPE);
      EXEC INV.sp_Gestionar @usuario,202,@xml,@nuevo OUTPUT,0;
      SET @producto=CONVERT(INT,@nuevo);
     END;
     UPDATE @filas SET producto=@producto WHERE ordinal=@ordinal;
    END;
    IF NOT EXISTS(SELECT 1 FROM INV.ITEM WHERE ID_ITEM=@producto AND ID_FAMILIA=@familia AND ESTADO_REGISTRO=1)
     THROW 51002,N'El modelo no pertenece al tipo seleccionado.',1;
    FETCH NEXT FROM modelos INTO @ordinal,@familia,@producto,@linea;
   END;
   CLOSE modelos; DEALLOCATE modelos;
   IF EXISTS(SELECT producto FROM @filas GROUP BY producto HAVING COUNT(*)>1)
    THROW 51002,N'Agrupe las unidades del mismo modelo en una línea.',1;

   DECLARE @docs TABLE(id INT PRIMARY KEY);
   INSERT @docs SELECT n.value('(text())[1]','int') FROM @datos.nodes('/request/documentIds/item') x(n);
   DECLARE comprobantes CURSOR LOCAL FAST_FORWARD FOR SELECT n.query('.') FROM @datos.nodes('/request/documents/item') x(n);
   OPEN comprobantes; FETCH NEXT FROM comprobantes INTO @linea;
   WHILE @@FETCH_STATUS=0 BEGIN
    SET @xml=(SELECT @tercero institutionId,@linea.query('/item/*') FOR XML PATH('request'),TYPE);
    EXEC INV.sp_Gestionar @usuario,702,@xml,@nuevo OUTPUT,0;
    INSERT @docs VALUES(CONVERT(INT,@nuevo));
    FETCH NEXT FROM comprobantes INTO @linea;
   END;
   CLOSE comprobantes; DEALLOCATE comprobantes;
   SET @documentos=(SELECT id [item] FROM @docs ORDER BY id FOR XML PATH(''),ROOT('documentIds'),TYPE);
   SET @lineas=(SELECT producto productId,cantidad quantity,precio unitPrice FROM @filas ORDER BY ordinal FOR XML PATH('item'),ROOT('lines'),TYPE);
   SET @xml=(SELECT @datos.value('(/request/typeId/text())[1]','int') typeId,@tercero institutionId,
    @datos.value('(/request/date/text())[1]','date') [date],@datos.value('(/request/reason/text())[1]','nvarchar(500)') reason,
    @lineas,@documentos FOR XML PATH('request'),TYPE);
   EXEC INV.sp_Gestionar @usuario,704,@xml,@operacion OUTPUT,0;
   UPDATE INV.REGISTRO_LOTE SET ID_OPERACION=@operacion WHERE CLAVE=@clave;

   DECLARE unidades CURSOR LOCAL FAST_FORWARD FOR SELECT producto,cantidad,datos FROM @filas ORDER BY familia,ordinal;
   OPEN unidades; FETCH NEXT FROM unidades INTO @producto,@cantidad,@linea;
   WHILE @@FETCH_STATUS=0 BEGIN
    SELECT @detalle=ID_DETALLE FROM INV.OPERACION_DETALLE WHERE ID_OPERACION=@operacion AND ID_ITEM=@producto;
    SET @especificaciones=@linea.query('/item/specifications');
    SET @n=1;
    WHILE @n<=@cantidad BEGIN
     SET @serie=NULLIF(LTRIM(RTRIM(@linea.value('(/item/serials/item[position()=sql:variable("@n")]/text())[1]','nvarchar(100)'))),N'');
     SET @xml=(SELECT @detalle intakeLineId,@ubicacion locationId,@responsable responsibleId,@serie serial,@especificaciones
      FOR XML PATH('request'),TYPE);
     EXEC INV.sp_Gestionar @usuario,302,@xml,@nuevo OUTPUT,0;
     UPDATE INV.ACTIVO SET ID_LOTE_REGISTRO=@clave WHERE ID_ACTIVO=@nuevo;
     -- Instantánea contable por unidad. Un cambio posterior de política no reescribe el pasado.
     DECLARE @precioValor DECIMAL(18,2)=TRY_CAST(@linea.value('(/item/unitPrice/text())[1]','nvarchar(50)') AS DECIMAL(18,2)),
      @categoriaValor INT=TRY_CAST(@linea.value('(/item/accountingCategoryId/text())[1]','nvarchar(20)') AS INT),
      @fechaValorTexto NVARCHAR(30)=NULLIF(@linea.value('(/item/availableForUseDate/text())[1]','nvarchar(30)'),N''),
      @fechaValor DATE;
     SET @fechaValor=TRY_CAST(@fechaValorTexto AS DATE);
     IF @precioValor IS NULL OR @precioValor NOT BETWEEN 0 AND 999999999999.99
      OR (@fechaValorTexto IS NOT NULL AND @fechaValor IS NULL)
      THROW 51002,N'Indique precio por unidad en PEN y una fecha de uso válida u omítala si está pendiente.',1;
     INSERT INV.ACTIVO_VALORACION(ID_ACTIVO,ID_CATEGORIA,CATEGORIA,CUENTA,REVISION,PRECIO,RESIDUAL,DEPRECIABLE,VIDA_MESES,FECHA_USO,ID_USUARIO)
      SELECT @nuevo,ID_CATEGORIA,NOMBRE,CUENTA,REVISION,@precioValor,
       ROUND(@precioValor*RESIDUAL_PORCENTAJE/100,2),DEPRECIABLE,VIDA_MESES,@fechaValor,@usuario
      FROM INV.POLITICA_DEPRECIACION WITH(HOLDLOCK) WHERE ID_CATEGORIA=@categoriaValor;
     IF @@ROWCOUNT=0 THROW 51002,N'Seleccione la categoría contable de cada producto.',1;
     SET @n+=1;
    END;
    FETCH NEXT FROM unidades INTO @producto,@cantidad,@linea;
   END;
   CLOSE unidades; DEALLOCATE unidades;
  END;
  COMMIT;
  SELECT a.ID_ACTIVO id,a.CODIGO_PATRIMONIAL code,a.TOKEN_QR token,a.NUMERO_SERIE serial,
   COALESCE(a.NOMBRE_PRODUCTO,i.DESCRIPCION) name,f.NOMBRE family,l.ID_OPERACION intakeId
  FROM INV.ACTIVO a JOIN INV.ITEM i ON i.ID_ITEM=a.ID_ITEM JOIN INV.FAMILIA_PRODUCTO f ON f.ID_FAMILIA=i.ID_FAMILIA
  JOIN INV.REGISTRO_LOTE l ON l.CLAVE=a.ID_LOTE_REGISTRO
  WHERE l.CLAVE=@clave AND SEC.fnPuedeActivo(@usuario,a.ID_ACTIVO)=1 ORDER BY a.ID_ACTIVO;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
COMMIT;
GO
