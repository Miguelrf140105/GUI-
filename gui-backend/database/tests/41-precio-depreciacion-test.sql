-- Exclusivo para copia restaurada; nunca ejecutar estas operaciones sobre GUI_BP.
SET NOCOUNT ON;
IF DB_NAME() NOT LIKE 'GUI_DEP_TEST[_]%' THROW 51000,N'Solo se admite una copia GUI_DEP_TEST_.',1;
DECLARE @familia INT,@id INT,@cantidad INT,@clave UNIQUEIDENTIFIER=NEWID(),@xml XML,
 @ubicacion INT=(SELECT TOP(1) ID_UBICACION FROM INV.UBICACION WHERE ESTADO_REGISTRO=1),
 @tercero INT=(SELECT TOP(1) ID_TERCERO FROM INV.TERCERO WHERE ESTADO_REGISTRO=1);
SELECT @familia=ID_FAMILIA FROM INV.FAMILIA_PRODUCTO WHERE NOMBRE=N'Prueba valoración aislada' AND ID_CATEGORIA_PARAM=101;
IF @familia IS NULL BEGIN
 INSERT INV.FAMILIA_PRODUCTO(NOMBRE,ID_CATEGORIA_PARAM) VALUES(N'Prueba valoración aislada',101);
 SET @familia=SCOPE_IDENTITY();
END;
SET @xml=(SELECT @clave idempotencyKey,1 typeId,@tercero institutionId,'2026-10-05' [date],@ubicacion locationId,
 (SELECT @familia familyId,N'Equipo de prueba contable' name,2 quantity,4420.00 unitPrice,5 accountingCategoryId,
 '2026-11-06' availableForUseDate,CONVERT(XML,'<serials/><specifications/>') FOR XML PATH('item'),ROOT('lines'),TYPE),
 CONVERT(XML,'<documentIds/><documents/>') FOR XML PATH('request'),TYPE);
EXEC INV.sp_InventarioRegistrar 1,@xml;
IF (SELECT COUNT(*) FROM INV.ACTIVO_VALORACION v JOIN INV.ACTIVO a ON a.ID_ACTIVO=v.ID_ACTIVO WHERE a.ID_LOTE_REGISTRO=@clave)<>2
 THROW 51000,N'No se valoraron las dos unidades.',1;
IF EXISTS(SELECT 1 FROM INV.ACTIVO_VALORACION v JOIN INV.ACTIVO a ON a.ID_ACTIVO=v.ID_ACTIVO WHERE a.ID_LOTE_REGISTRO=@clave AND (v.PRECIO<>4420 OR v.VIDA_MESES<>48 OR v.FECHA_USO<>'2026-11-06'))
 THROW 51000,N'La instantánea contable no coincide.',1;
EXEC INV.sp_InventarioRegistrar 1,@xml;
IF (SELECT COUNT(*) FROM INV.ACTIVO WHERE ID_LOTE_REGISTRO=@clave)<>2 THROW 51000,N'El reintento duplicó unidades.',1;
PRINT 'PASS: precio por unidad, política, fecha y reintento idempotente.';
SELECT @id=MIN(ID_ACTIVO) FROM INV.ACTIVO WHERE ID_LOTE_REGISTRO=@clave;
EXEC INV.sp_ValoracionObtener 1,@id;

-- La actualización de una política nunca reescribe las instantáneas existentes.
EXEC INV.sp_PoliticaDepreciacionGuardar 1,N'<request><categoryId>5</categoryId><name>Equipos de cómputo</name><accountCode>336111</accountCode><depreciable>true</depreciable><usefulLifeMonths>60</usefulLifeMonths><residualPercent>10</residualPercent><expectedVersion>1</expectedVersion><reason>Prueba de conservación histórica</reason></request>';
IF EXISTS(SELECT 1 FROM INV.ACTIVO_VALORACION WHERE ID_ACTIVO=@id AND (VIDA_MESES<>48 OR RESIDUAL<>0))
 THROW 51000,N'Un cambio de política alteró unidades anteriores.',1;
PRINT 'PASS: revisión de política preserva unidades valoradas.';

-- Activo histórico: completar costo una vez y fecha pendiente en otra operación.
DECLARE @historico INT=(SELECT TOP(1) ID_ACTIVO FROM INV.ACTIVO a WHERE ESTADO_REGISTRO IN(10,11)
 AND NOT EXISTS(SELECT 1 FROM INV.ACTIVO_VALORACION v WHERE v.ID_ACTIVO=a.ID_ACTIVO));
IF @historico IS NULL THROW 51000,N'La copia necesita un activo histórico sin valoración.',1;
EXEC INV.sp_ValoracionInicial 1,@historico,N'<request><accountingCategoryId>4</accountingCategoryId><unitPrice>1000</unitPrice></request>';
EXEC INV.sp_ValoracionInicial 1,@historico,N'<request><accountingCategoryId>4</accountingCategoryId><unitPrice>1000</unitPrice><availableForUseDate>2026-11-15</availableForUseDate></request>';
IF NOT EXISTS(SELECT 1 FROM INV.ACTIVO_VALORACION WHERE ID_ACTIVO=@historico AND PRECIO=1000 AND FECHA_USO='2026-11-15')
 THROW 51000,N'No se completó la fecha pendiente.',1;
PRINT 'PASS: valoración histórica y puesta en uso sin cambiar costo.';
GO
DECLARE @ok BIT=0;
BEGIN TRY
 EXEC INV.sp_PoliticaDepreciacionGuardar 1,N'<request><categoryId>5</categoryId><name>Cómputo</name><accountCode>336111</accountCode><depreciable>true</depreciable><usefulLifeMonths>48</usefulLifeMonths><residualPercent>0</residualPercent><expectedVersion>1</expectedVersion><reason>Revisión obsoleta</reason></request>';
END TRY BEGIN CATCH
 IF ERROR_NUMBER()=51009 SET @ok=1; ELSE THROW;
END CATCH;
IF @ok=0 THROW 51000,N'No se detectó la edición concurrente.',1;
PRINT 'PASS: rechazo de revisión obsoleta.';
GO
DECLARE @ok BIT=0;
BEGIN TRY EXEC INV.sp_ValoracionObtener 999999,1; END TRY BEGIN CATCH
 IF ERROR_NUMBER()=51003 SET @ok=1; ELSE THROW;
END CATCH;
IF @ok=0 THROW 51000,N'Consulta sin permiso no fue rechazada.',1;
PRINT 'PASS: permiso de consulta.';
GO
DECLARE @ok BIT=0,@antes INT=(SELECT COUNT(*) FROM INV.ACTIVO),@xml XML,
 @familia INT=(SELECT TOP(1) ID_FAMILIA FROM INV.FAMILIA_PRODUCTO WHERE NOMBRE=N'Prueba valoración aislada'),
 @ubicacion INT=(SELECT TOP(1) ID_UBICACION FROM INV.UBICACION WHERE ESTADO_REGISTRO=1),
 @tercero INT=(SELECT TOP(1) ID_TERCERO FROM INV.TERCERO WHERE ESTADO_REGISTRO=1);
SET @xml=(SELECT NEWID() idempotencyKey,1 typeId,@tercero institutionId,'2026-10-05' [date],@ubicacion locationId,
 (SELECT @familia familyId,N'Equipo inválido sin precio' name,1 quantity,5 accountingCategoryId,
 CONVERT(XML,'<serials/><specifications/>') FOR XML PATH('item'),ROOT('lines'),TYPE),
 CONVERT(XML,'<documentIds/><documents/>') FOR XML PATH('request'),TYPE);
BEGIN TRY EXEC INV.sp_InventarioRegistrar 1,@xml; END TRY BEGIN CATCH
 IF ERROR_NUMBER()=51002 SET @ok=1; ELSE THROW;
END CATCH;
IF @ok=0 OR (SELECT COUNT(*) FROM INV.ACTIVO)<>@antes THROW 51000,N'El fallo monetario no revirtió la recepción.',1;
PRINT 'PASS: precio obligatorio y reversión atómica.';
GO
