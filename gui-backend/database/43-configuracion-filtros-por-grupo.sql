-- Consultas de Configuración por CODIGO_GRUPO real, antes de paginar.
-- No cambia parámetros, códigos, asociaciones ni políticas. Probar primero en copia.
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
BEGIN TRAN;
GO
IF OBJECT_ID('INV.sp_ConfiguracionGrupos','P') IS NULL EXEC('CREATE PROCEDURE INV.sp_ConfiguracionGrupos AS RETURN;');
GO
ALTER PROCEDURE INV.sp_ConfiguracionGrupos @usuario INT AS
BEGIN
 SET NOCOUNT ON;
 IF SEC.fnTienePermiso(@usuario,1101)=0 THROW 51003,N'No tienes acceso a Configuración.',1;
 SELECT ID_PARAMETRO_TIPO id,CODIGO_GRUPO code,NOMBRE_GRUPO name
 FROM SYST.PARAMETRO_TIPO WHERE SEC.fnTienePermiso(@usuario,1101)=1
 ORDER BY ID_PARAMETRO_TIPO;
END;
GO
IF OBJECT_ID('INV.sp_ConfiguracionListar','P') IS NULL EXEC('CREATE PROCEDURE INV.sp_ConfiguracionListar AS RETURN;');
GO
ALTER PROCEDURE INV.sp_ConfiguracionListar
 @usuario INT,@codigoGrupo NVARCHAR(50)=NULL,@offset INT=0,@take INT=11 AS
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
GO
COMMIT;
GO
