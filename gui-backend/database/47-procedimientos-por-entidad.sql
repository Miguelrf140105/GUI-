-- Migración 47: contratos por entidad con selector local @LITIPSQL, estilo BDKM.
-- Requiere 46. No cambia tablas, filas, permisos, claves ni códigos históricos de auditoría.
:ON ERROR EXIT
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON; SET XACT_ABORT ON; BEGIN TRANSACTION;
GO

/*
 PROCEDIMIENTO : INV.CON_RESUMEN
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE [INV].[CON_RESUMEN]
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    -- 3: INDICADORES DEL RESUMEN
    IF @LITIPSQL = 3
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 101) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT (SELECT COUNT(*)
                    FROM   INV.ACTIVO AS a
                    WHERE  a.ESTADO_REGISTRO <> 2
                           AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1) AS assets,
                   (SELECT COUNT(*)
                    FROM   INV.MOVIMIENTO AS m
                    WHERE  SEC.fnPuedeActivo(@LIUSUARI, m.ID_ACTIVO) = 1
                           AND m.FECHA >= DATEFROMPARTS(YEAR(SYSUTCDATETIME()), MONTH(SYSUTCDATETIME()), 1)
                           AND m.FECHA < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(SYSUTCDATETIME()), MONTH(SYSUTCDATETIME()), 1))) AS movements,
                   (SELECT COUNT(*)
                    FROM   INV.ACTIVO AS a
                    WHERE  a.ESTADO_REGISTRO <> 2
                           AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1
                           AND a.ESTADO_REGISTRO = 11) AS maintenance,
                   (SELECT COUNT(*)
                    FROM   INV.MOVIMIENTO AS m
                    WHERE  SEC.fnPuedeActivo(@LIUSUARI, m.ID_ACTIVO) = 1
                           AND m.ESTADO_REGISTRO = 201) AS pending;
            RETURN;
        END
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- 1: OPERACIÓN DEL CONTRATO; 2: OPERACIÓN DEL CONTRATO
        IF @LITIPSQL IN (1, 2)
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 101) = 0
                    THROW 51003, N'Permiso insuficiente.', 1;
                -- 1: OPERACIÓN DEL CONTRATO
                IF @LITIPSQL = 1
                    BEGIN
                        DECLARE @LDMES AS DATE = DATEFROMPARTS(YEAR(SYSUTCDATETIME()), MONTH(SYSUTCDATETIME()), 1);
                        WITH     meses
                        AS       (SELECT DATEADD(MONTH, -5, @LDMES) AS fecha
                                  UNION ALL
                                  SELECT DATEADD(MONTH, 1, fecha)
                                  FROM   meses
                                  WHERE  fecha < @LDMES)
                        SELECT   CONVERT (CHAR (7), m.fecha, 126) AS label,
                                 COUNT(k.ID_KARDEX) AS count
                        FROM     meses AS m
                                 LEFT OUTER JOIN
                                 INV.KARDEX_MOVIMIENTO AS k
                                 ON k.FECHA_MOVIMIENTO >= m.fecha
                                    AND k.FECHA_MOVIMIENTO < DATEADD(MONTH, 1, m.fecha)
                                    AND SEC.fnPuedeActivo(@LIUSUARI, k.ID_ACTIVO) = 1
                        GROUP BY m.fecha
                        ORDER BY m.fecha;
                    END
                -- 2: OPERACIÓN DEL CONTRATO
                IF @LITIPSQL = 2
                    SELECT   f.NOMBRE AS name,
                             COUNT(*) AS count
                    FROM     INV.ACTIVO AS a
                             INNER JOIN
                             INV.ITEM AS i
                             ON i.ID_ITEM = a.ID_ITEM
                             INNER JOIN
                             INV.FAMILIA_PRODUCTO AS f
                             ON f.ID_FAMILIA = i.ID_FAMILIA
                    WHERE    a.ESTADO_REGISTRO <> 2
                             AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1
                    GROUP BY f.ID_FAMILIA, f.NOMBRE
                    ORDER BY count DESC;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO

/*
 PROCEDIMIENTO : INV.CON_ACTIVO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE [INV].[CON_ACTIVO]
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LGTOKENQ        UNIQUEIDENTIFIER=NULL,
    @LIACTIVO        INT=NULL,
    @LSBUSCAR        NVARCHAR (200)=NULL,
    @LIFAMILI        INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    -- 7: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 7
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   a.ID_ACTIVO AS id,
                     a.ID_ITEM AS productId,
                     (SELECT   TOP (1) fp.ID_FOTO
                      FROM     DOC.FOTO_PRODUCTO AS fp
                      WHERE    fp.ID_ITEM = a.ID_ITEM
                               AND fp.ESTADO_REGISTRO = 1
                      ORDER BY fp.PRINCIPAL DESC, fp.FECHA, fp.ID_FOTO) AS photoId,
                     a.CODIGO_PATRIMONIAL AS code,
                     a.TOKEN_QR AS token,
                     COALESCE (a.NOMBRE_PRODUCTO, i.DESCRIPCION) AS name,
                     i.MARCA AS brand,
                     i.MODELO AS model,
                     f.NOMBRE AS family,
                     p.VALOR_TEXTO AS category,
                     a.NUMERO_SERIE AS serial,
                     u.NOMBRE AS location,
                     a.ID_UBICACION_ACTUAL AS locationId,
                     r.NOMBRE AS responsible,
                     a.ESTADO_REGISTRO AS stateId,
                     e.DESCRIPCION AS status,
                     (SELECT   TOP (1) em.DESCRIPCION
                      FROM     INV.MOVIMIENTO AS m
                               INNER JOIN
                               SYST.ESTADO_REGISTROS AS em
                               ON em.ESTADO_REGISTRO = m.ESTADO_REGISTRO
                      WHERE    m.ID_ACTIVO = a.ID_ACTIVO
                               AND m.ESTADO_REGISTRO IN (201, 202, 204)
                      ORDER BY m.ID_MOVIMIENTO DESC) AS movementStatus
            FROM     INV.ACTIVO AS a
                     INNER JOIN
                     INV.ITEM AS i
                     ON i.ID_ITEM = a.ID_ITEM
                     INNER JOIN
                     INV.FAMILIA_PRODUCTO AS f
                     ON f.ID_FAMILIA = i.ID_FAMILIA
                     INNER JOIN
                     SYST.PARAMETRO_VALOR AS p
                     ON p.ID_PARAMETRO_VALOR = f.ID_CATEGORIA_PARAM
                     LEFT OUTER JOIN
                     INV.UBICACION AS u
                     ON u.ID_UBICACION = a.ID_UBICACION_ACTUAL
                     LEFT OUTER JOIN
                     SEC.USUARIO AS r
                     ON r.ID_USUARIO = a.ID_RESPONSABLE
                     INNER JOIN
                     SYST.ESTADO_REGISTROS AS e
                     ON e.ESTADO_REGISTRO = a.ESTADO_REGISTRO
            WHERE    a.ESTADO_REGISTRO <> 2
                     AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1
            ORDER BY a.ID_ACTIVO DESC
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2, 3, 4, 5, 6)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- 1: ACTIVO POR QR
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                DECLARE @LIACTI01 AS INT = (SELECT ID_ACTIVO
                                            FROM   INV.ACTIVO
                                            WHERE  TOKEN_QR = @LGTOKENQ);
                IF @LIACTI01 IS NULL
                    THROW 51004, N'Activo inexistente.', 1;
                IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                   OR SEC.fnPuedeActivo(@LIUSUARI, @LIACTI01) = 0
                    THROW 51003, N'Activo fuera de su alcance.', 1;
                SELECT a.ID_ACTIVO AS id,
                       a.ID_ITEM AS productId,
                       (SELECT   TOP (1) fp.ID_FOTO
                        FROM     DOC.FOTO_PRODUCTO AS fp
                        WHERE    fp.ID_ITEM = a.ID_ITEM
                                 AND fp.ESTADO_REGISTRO = 1
                        ORDER BY fp.PRINCIPAL DESC, fp.FECHA, fp.ID_FOTO) AS photoId,
                       a.CODIGO_PATRIMONIAL AS code,
                       a.TOKEN_QR AS token,
                       COALESCE (a.NOMBRE_PRODUCTO, i.DESCRIPCION) AS name,
                       i.MARCA AS brand,
                       i.MODELO AS model,
                       f.NOMBRE AS family,
                       p.VALOR_TEXTO AS category,
                       a.NUMERO_SERIE AS serial,
                       u.NOMBRE AS location,
                       r.NOMBRE AS responsible,
                       e.DESCRIPCION AS status,
                       a.ESTADO_REGISTRO AS stateId,
                       (SELECT TOP 1 m.ID_MOVIMIENTO
                        FROM   INV.MOVIMIENTO AS m
                        WHERE  m.ID_ACTIVO = a.ID_ACTIVO
                               AND m.ESTADO_REGISTRO IN (201, 202, 204)) AS movementId
                FROM   INV.ACTIVO AS a
                       INNER JOIN
                       INV.ITEM AS i
                       ON i.ID_ITEM = a.ID_ITEM
                       INNER JOIN
                       INV.FAMILIA_PRODUCTO AS f
                       ON f.ID_FAMILIA = i.ID_FAMILIA
                       INNER JOIN
                       SYST.PARAMETRO_VALOR AS p
                       ON p.ID_PARAMETRO_VALOR = f.ID_CATEGORIA_PARAM
                       LEFT OUTER JOIN
                       INV.UBICACION AS u
                       ON u.ID_UBICACION = a.ID_UBICACION_ACTUAL
                       LEFT OUTER JOIN
                       SEC.USUARIO AS r
                       ON r.ID_USUARIO = a.ID_RESPONSABLE
                       INNER JOIN
                       SYST.ESTADO_REGISTROS AS e
                       ON e.ESTADO_REGISTRO = a.ESTADO_REGISTRO
                WHERE  a.ID_ACTIVO = @LIACTI01;
                RETURN;
            END
        -- 2: KARDEX_OBTENER HISTORIAL PRODUCTO
        IF @LITIPSQL = 2
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                   OR SEC.fnPuedeActivo(@LIUSUARI, @LIACTIVO) = 0
                    THROW 51003, N'Activo fuera de su alcance.', 1;
                SELECT   k.ID_KARDEX AS id,
                         t.DESCRIPCION AS type,
                         k.ORIGEN_HISTORICO AS origin,
                         k.DESTINO_HISTORICO AS destination,
                         e.DESCRIPCION AS status,
                         k.FECHA_MOVIMIENTO AS date,
                         u.NOMBRE AS executedBy,
                         au.NOMBRE AS authorizedBy,
                         k.OBSERVACIONES AS reason
                FROM     INV.KARDEX_MOVIMIENTO AS k
                         INNER JOIN
                         INV.TIPO_MOVIMIENTO AS t
                         ON t.ID_TIPO_MOVIMIENTO = k.ID_TIPO_MOVIMIENTO
                         INNER JOIN
                         SYST.ESTADO_REGISTROS AS e
                         ON e.ESTADO_REGISTRO = k.ID_ESTADO_EVENTO
                         INNER JOIN
                         SEC.USUARIO AS u
                         ON u.ID_USUARIO = k.ID_USUARIO_EJECUTA
                         LEFT OUTER JOIN
                         SEC.USUARIO AS au
                         ON au.ID_USUARIO = k.ID_USUARIO_AUTORIZA
                WHERE    k.ID_ACTIVO = @LIACTIVO
                ORDER BY k.FECHA_MOVIMIENTO DESC, k.ID_KARDEX DESC;
                RETURN;
            END
        -- 3: ESPECIFICACIONES
        IF @LITIPSQL = 3
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                   OR SEC.fnPuedeActivo(@LIUSUARI, @LIACTIVO) = 0
                    THROW 51003, N'Activo fuera de alcance.', 1;
                SELECT e.ID_ESPECIFICACION AS id,
                       e.NOMBRE AS name,
                       s.VALOR_TEXTO AS value,
                       e.UNIDAD AS unit
                FROM   INV.ACTIVO_ESPECIFICACION AS s
                       INNER JOIN
                       INV.ESPECIFICACION_TECNICA AS e
                       ON e.ID_ESPECIFICACION = s.ID_ESPECIFICACION
                WHERE  s.ID_ACTIVO = @LIACTIVO;
                RETURN;
            END
        -- 4: ACTIVO BUSCAR
        IF @LITIPSQL = 4
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                    THROW 51003, N'Permiso insuficiente.', 1;
                DECLARE @LIIDREGI AS INT = TRY_CAST (@LSBUSCAR AS INT), @LGQR AS UNIQUEIDENTIFIER = TRY_CAST (@LSBUSCAR AS UNIQUEIDENTIFIER), @LGTOKE01 AS UNIQUEIDENTIFIER;
                SELECT @LGTOKE01 = TOKEN_QR
                FROM   INV.ACTIVO
                WHERE  (ID_ACTIVO = @LIIDREGI
                        OR CODIGO_PATRIMONIAL = @LSBUSCAR
                        OR TOKEN_QR = @LGQR)
                       AND SEC.fnPuedeActivo(@LIUSUARI, ID_ACTIVO) = 1;
                IF @LGTOKE01 IS NULL
                    THROW 51004, N'No se encontró el activo dentro de su alcance.', 1;
                EXECUTE INV.CON_ACTIVO @LITIPSQL = 1, @LIUSUARI = @LIUSUARI, @LGTOKENQ = @LGTOKE01;
                RETURN;
            END
        -- 5: ACTIVO EDICION OBTENER
        IF @LITIPSQL = 5
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 302) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                   OR SEC.fnPuedeActivo(@LIUSUARI, @LIACTIVO) = 0
                    THROW 51003, N'No tienes acceso a la edición de este equipo.', 1;
                SELECT a.ID_ACTIVO AS id,
                       a.CODIGO_PATRIMONIAL AS code,
                       a.TOKEN_QR AS token,
                       a.ID_ITEM AS productId,
                       COALESCE (a.NOMBRE_PRODUCTO, i.DESCRIPCION) AS name,
                       i.MARCA AS brand,
                       i.MODELO AS model,
                       a.NUMERO_SERIE AS serial,
                       i.ID_FAMILIA AS familyId,
                       f.ID_CATEGORIA_PARAM AS categoryId,
                       a.ID_UBICACION_ACTUAL AS locationId,
                       a.ID_RESPONSABLE AS responsibleId,
                       a.ESTADO_REGISTRO AS stateId,
                       COALESCE (a.FECHA_ADQUISICION, o.FECHA) AS acquisitionDate,
                       CONVERT (VARCHAR (16), CONVERT (VARBINARY (8), a.VERSION), 2) AS expectedVersion,
                       CONVERT (VARCHAR (16), CONVERT (VARBINARY (8), v.VERSION_EDICION), 2) AS expectedValuationVersion,
                       CAST (CASE WHEN v.ID_ACTIVO IS NULL THEN 0 ELSE 1 END AS BIT) AS valuationConfigured,
                       v.ID_CATEGORIA AS accountingCategoryId,
                       v.PRECIO AS unitPrice,
                       v.RESIDUAL AS residualValue,
                       v.DEPRECIABLE AS depreciable,
                       v.VIDA_MESES AS usefulLifeMonths,
                       v.FECHA_USO AS availableForUseDate
                FROM   INV.ACTIVO AS a
                       INNER JOIN
                       INV.ITEM AS i
                       ON i.ID_ITEM = a.ID_ITEM
                       INNER JOIN
                       INV.FAMILIA_PRODUCTO AS f
                       ON f.ID_FAMILIA = i.ID_FAMILIA
                       INNER JOIN
                       INV.OPERACION_DETALLE AS d
                       ON d.ID_DETALLE = a.ID_DETALLE_INGRESO
                       INNER JOIN
                       INV.OPERACION AS o
                       ON o.ID_OPERACION = d.ID_OPERACION
                       LEFT OUTER JOIN
                       INV.ACTIVO_VALORACION AS v
                       ON v.ID_ACTIVO = a.ID_ACTIVO
                WHERE  a.ID_ACTIVO = @LIACTIVO
                       AND a.ESTADO_REGISTRO <> 2
                       AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1
                       AND SEC.fnTienePermiso(@LIUSUARI, 301) = 1
                       AND SEC.fnTienePermiso(@LIUSUARI, 302) = 1
                       AND SEC.fnTienePermiso(@LIUSUARI, 504) = 1;
                RETURN;
            END
        -- 6: ACTIVO EDICION CAMPOS
        IF @LITIPSQL = 6
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 302) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                    THROW 51003, N'No tienes acceso a esta acción.', 1;
                IF NOT EXISTS (SELECT 1
                               FROM   INV.FAMILIA_PRODUCTO
                               WHERE  ID_FAMILIA = @LIFAMILI
                                      AND ESTADO_REGISTRO = 1)
                    THROW 51002, N'Selecciona un tipo de equipo disponible.', 1;
                SELECT e.ID_ESPECIFICACION AS id,
                       e.NOMBRE AS name,
                       e.TIPO_DATO AS dataType,
                       e.UNIDAD AS unit,
                       f.OBLIGATORIO AS required
                FROM   INV.FAMILIA_ESPECIFICACION AS f
                       INNER JOIN
                       INV.ESPECIFICACION_TECNICA AS e
                       ON e.ID_ESPECIFICACION = f.ID_ESPECIFICACION
                WHERE  f.ID_FAMILIA = @LIFAMILI;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
IF OBJECT_ID(N'INV.CON_MOVIMIENTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_MOVIMIENTO AS RETURN;');
GO

/*
 PROCEDIMIENTO : INV.CON_MOVIMIENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.CON_MOVIMIENTO
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 1
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 401) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   m.ID_MOVIMIENTO AS id,
                     CAST (CASE WHEN m.ID_TIPO_MOVIMIENTO IN (4, 7) THEN 1 ELSE 0 END AS BIT) AS definitive,
                     m.ID_ACTIVO AS assetId,
                     a.CODIGO_PATRIMONIAL AS code,
                     COALESCE (a.NOMBRE_PRODUCTO, i.DESCRIPCION) AS name,
                     t.DESCRIPCION AS type,
                     o.NOMBRE AS origin,
                     d.NOMBRE AS destination,
                     te.NOMBRE AS institution,
                     s.NOMBRE AS requestedBy,
                     e.DESCRIPCION AS status,
                     m.ESTADO_REGISTRO AS stateId,
                     m.FECHA AS date,
                     m.MOTIVO AS reason
            FROM     INV.MOVIMIENTO AS m
                     INNER JOIN
                     INV.ACTIVO AS a
                     ON a.ID_ACTIVO = m.ID_ACTIVO
                     INNER JOIN
                     INV.ITEM AS i
                     ON i.ID_ITEM = a.ID_ITEM
                     INNER JOIN
                     INV.TIPO_MOVIMIENTO AS t
                     ON t.ID_TIPO_MOVIMIENTO = m.ID_TIPO_MOVIMIENTO
                     LEFT OUTER JOIN
                     INV.UBICACION AS o
                     ON o.ID_UBICACION = m.ID_UBICACION_ORIGEN
                     LEFT OUTER JOIN
                     INV.UBICACION AS d
                     ON d.ID_UBICACION = m.ID_UBICACION_DESTINO
                     LEFT OUTER JOIN
                     INV.TERCERO AS te
                     ON te.ID_TERCERO = m.ID_TERCERO
                     INNER JOIN
                     SEC.USUARIO AS s
                     ON s.ID_USUARIO = m.ID_USUARIO_SOLICITA
                     INNER JOIN
                     SYST.ESTADO_REGISTROS AS e
                     ON e.ESTADO_REGISTRO = m.ESTADO_REGISTRO
            WHERE    SEC.fnPuedeActivo(@LIUSUARI, m.ID_ACTIVO) = 1
            ORDER BY m.ID_MOVIMIENTO DESC
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
END
GO
IF OBJECT_ID(N'INV.CON_UBICACION',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_UBICACION AS RETURN;');
GO

/*
 PROCEDIMIENTO : INV.CON_UBICACION
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.CON_UBICACION
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 1
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 501) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   u.ID_UBICACION AS id,
                     u.CODIGO AS code,
                     u.NOMBRE AS name,
                     u.ID_UBICACION_PADRE AS parentId,
                     p.NOMBRE AS parent,
                     u.ESTADO_REGISTRO AS stateId,
                     u.ID_TIPO_ESPACIO_PARAM AS typeId,
                     t.VALOR_TEXTO AS type,
                     u.ID_RESPONSABLE AS responsibleId,
                     r.NOMBRE AS responsible,
                     (SELECT COUNT(*)
                      FROM   INV.ACTIVO AS a
                      WHERE  a.ID_UBICACION_ACTUAL = u.ID_UBICACION
                             AND a.ESTADO_REGISTRO <> 2) AS quantity,
                     e.DESCRIPCION AS status
            FROM     INV.UBICACION AS u
                     LEFT OUTER JOIN
                     INV.UBICACION AS p
                     ON p.ID_UBICACION = u.ID_UBICACION_PADRE
                     INNER JOIN
                     SYST.PARAMETRO_VALOR AS t
                     ON t.ID_PARAMETRO_VALOR = u.ID_TIPO_ESPACIO_PARAM
                     LEFT OUTER JOIN
                     SEC.USUARIO AS r
                     ON r.ID_USUARIO = u.ID_RESPONSABLE
                     INNER JOIN
                     SYST.ESTADO_REGISTROS AS e
                     ON e.ESTADO_REGISTRO = u.ESTADO_REGISTRO
            WHERE    u.ID_UBICACION IN (SELECT ID_UBICACION
                                        FROM   SEC.fnUbicaciones(@LIUSUARI))
            ORDER BY u.ID_UBICACION
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
END
GO
IF OBJECT_ID(N'INV.CON_MANTENIMIENTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_MANTENIMIENTO AS RETURN;');
GO

/*
 PROCEDIMIENTO : INV.CON_MANTENIMIENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.CON_MANTENIMIENTO
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 1
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 601) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   m.ID_MANTENIMIENTO AS id,
                     a.CODIGO_PATRIMONIAL AS code,
                     COALESCE (a.NOMBRE_PRODUCTO, i.DESCRIPCION) AS name,
                     m.FECHA_PROGRAMADA AS date,
                     m.DESCRIPCION AS description,
                     u.NOMBRE AS technician,
                     e.DESCRIPCION AS status,
                     m.ESTADO_REGISTRO AS stateId
            FROM     INV.MANTENIMIENTO AS m
                     INNER JOIN
                     INV.ACTIVO AS a
                     ON a.ID_ACTIVO = m.ID_ACTIVO
                     INNER JOIN
                     INV.ITEM AS i
                     ON i.ID_ITEM = a.ID_ITEM
                     INNER JOIN
                     SEC.USUARIO AS u
                     ON u.ID_USUARIO = m.ID_TECNICO
                     INNER JOIN
                     SYST.ESTADO_REGISTROS AS e
                     ON e.ESTADO_REGISTRO = m.ESTADO_REGISTRO
            WHERE    a.ESTADO_REGISTRO <> 2
                     AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1
            ORDER BY m.FECHA_PROGRAMADA, m.ID_MANTENIMIENTO
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
END
GO
IF OBJECT_ID(N'DOC.CON_DOCUMENTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE DOC.CON_DOCUMENTO AS RETURN;');
GO

/*
 PROCEDIMIENTO : DOC.CON_DOCUMENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE DOC.CON_DOCUMENTO
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 1
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 701) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   d.ID_DOCUMENTO AS id,
                     d.NUMERO AS number,
                     p.VALOR_TEXTO AS type,
                     t.NOMBRE AS institution,
                     d.ID_TERCERO AS institutionId,
                     d.FECHA AS date,
                     d.MONTO AS amount,
                     (SELECT COUNT(*)
                      FROM   DOC.ADJUNTO AS a
                      WHERE  a.ID_DOCUMENTO = d.ID_DOCUMENTO) AS files
            FROM     DOC.DOCUMENTO AS d
                     INNER JOIN
                     SYST.PARAMETRO_VALOR AS p
                     ON p.ID_PARAMETRO_VALOR = d.ID_TIPO_DOCUMENTO
                     INNER JOIN
                     INV.TERCERO AS t
                     ON t.ID_TERCERO = d.ID_TERCERO
            WHERE    EXISTS (SELECT 1
                             FROM   SEC.USUARIO_ALCANCE
                             WHERE  ID_USUARIO = @LIUSUARI
                                    AND ID_UBICACION IS NULL)
                     OR d.ID_USUARIO = @LIUSUARI
                     OR EXISTS (SELECT 1
                                FROM   DOC.OPERACION_DOCUMENTO AS od
                                       INNER JOIN
                                       INV.OPERACION_DETALLE AS odt
                                       ON odt.ID_OPERACION = od.ID_OPERACION
                                       INNER JOIN
                                       INV.ACTIVO AS a
                                       ON a.ID_DETALLE_INGRESO = odt.ID_DETALLE
                                WHERE  od.ID_DOCUMENTO = d.ID_DOCUMENTO
                                       AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1)
            ORDER BY d.ID_DOCUMENTO DESC
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
END
GO
IF OBJECT_ID(N'INV.CON_REPORTE',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.CON_REPORTE AS RETURN;');
GO

/*
 PROCEDIMIENTO : INV.CON_REPORTE
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.CON_REPORTE
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 1
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 801) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   u.ID_UBICACION AS id,
                     COALESCE (u.NOMBRE, N'Fuera de la institución') AS location,
                     f.NOMBRE AS family,
                     e.DESCRIPCION AS status,
                     COUNT(*) AS quantity
            FROM     INV.ACTIVO AS a
                     INNER JOIN
                     INV.ITEM AS i
                     ON i.ID_ITEM = a.ID_ITEM
                     INNER JOIN
                     INV.FAMILIA_PRODUCTO AS f
                     ON f.ID_FAMILIA = i.ID_FAMILIA
                     LEFT OUTER JOIN
                     INV.UBICACION AS u
                     ON u.ID_UBICACION = a.ID_UBICACION_ACTUAL
                     INNER JOIN
                     SYST.ESTADO_REGISTROS AS e
                     ON e.ESTADO_REGISTRO = a.ESTADO_REGISTRO
            WHERE    a.ESTADO_REGISTRO <> 2
                     AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1
            GROUP BY u.ID_UBICACION, u.NOMBRE, f.NOMBRE, e.DESCRIPCION
            ORDER BY u.ID_UBICACION, f.NOMBRE
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
END
GO

/*
 PROCEDIMIENTO : SEC.CON_USUARIO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE [SEC].[CON_USUARIO]
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LSUSUARI        NVARCHAR (80)=NULL,
    @LIIDREGI        INT=NULL,
    @LITIPCON        INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    -- 5: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 5
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 901) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   u.ID_USUARIO AS id,
                     u.NOMBRE AS name,
                     u.USERNAME AS username,
                     u.CORREO AS email,
                     e.DESCRIPCION AS status,
                     u.ESTADO_REGISTRO AS stateId,
                     STUFF((SELECT   N', ' + r.NOMBRE
                            FROM     SEC.ROL AS r
                                     INNER JOIN
                                     SEC.USUARIO_ROL AS ur
                                     ON ur.ID_ROL = r.ID_ROL
                            WHERE    ur.ID_USUARIO = u.ID_USUARIO
                            ORDER BY r.ID_ROL
                            FOR      XML PATH (''), TYPE).value('.', 'nvarchar(max)'), 1, 2, N'') AS roles
            FROM     SEC.USUARIO AS u
                     INNER JOIN
                     SYST.ESTADO_REGISTROS AS e
                     ON e.ESTADO_REGISTRO = u.ESTADO_REGISTRO
            ORDER BY u.ID_USUARIO
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2, 3, 4)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- 1: VERSION CLAVE
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SELECT COALESCE ((SELECT VERSION_CLAVE
                                  FROM   SEC.USUARIO
                                  WHERE  ID_USUARIO = @LIUSUARI
                                         AND ESTADO_REGISTRO = 1), -1) AS version;
                RETURN;
            END
        -- 2: LOGIN
        IF @LITIPSQL = 2
            BEGIN
                SET NOCOUNT ON;
                SELECT ID_USUARIO AS id,
                       USERNAME AS username,
                       PASSWORD_HASH AS passwordHash,
                       VERSION_CLAVE AS passwordVersion,
                       NOMBRE AS name
                FROM   SEC.USUARIO
                WHERE  USERNAME = @LSUSUARI
                       AND ESTADO_REGISTRO = 1;
                RETURN;
            END
        -- 3: IDENTIDAD
        IF @LITIPSQL = 3
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SELECT DISTINCT u.ID_USUARIO AS id,
                                u.USERNAME AS username,
                                u.NOMBRE AS name,
                                p.ID_PERMISO AS permissionId
                FROM   SEC.USUARIO AS u
                       LEFT OUTER JOIN
                       SEC.USUARIO_ROL AS ur
                       ON ur.ID_USUARIO = u.ID_USUARIO
                       LEFT OUTER JOIN
                       SEC.ROL AS r
                       ON r.ID_ROL = ur.ID_ROL
                          AND r.ESTADO_REGISTRO = 1
                       LEFT OUTER JOIN
                       SEC.ROL_PERMISO AS rp
                       ON rp.ID_ROL = r.ID_ROL
                       LEFT OUTER JOIN
                       SEC.PERMISO AS p
                       ON p.ID_PERMISO = rp.ID_PERMISO
                          AND SEC.fnTienePermiso(@LIUSUARI, p.ID_PERMISO) = 1
                WHERE  u.ID_USUARIO = @LIUSUARI
                       AND u.ESTADO_REGISTRO = 1;
                RETURN;
            END
        -- 4: USUARIO ASIGNACIONES
        IF @LITIPSQL = 4
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 901) = 0
                    THROW 51003, N'Permiso insuficiente.', 1;
                IF @LITIPCON = 1
                    SELECT ID_ROL AS id
                    FROM   SEC.USUARIO_ROL
                    WHERE  ID_USUARIO = @LIIDREGI;
                IF @LITIPCON = 2
                    SELECT ID_UBICACION AS id
                    FROM   SEC.USUARIO_ALCANCE
                    WHERE  ID_USUARIO = @LIIDREGI;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO

/*
 PROCEDIMIENTO : SEC.CON_ROL
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE [SEC].[CON_ROL]
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LIROL           INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    -- 2: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 2
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 1001) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   r.ID_ROL AS id,
                     r.NOMBRE AS name,
                     e.DESCRIPCION AS status,
                     (SELECT COUNT(*)
                      FROM   SEC.ROL_PERMISO AS rp
                      WHERE  rp.ID_ROL = r.ID_ROL) AS permissions
            FROM     SEC.ROL AS r
                     INNER JOIN
                     SYST.ESTADO_REGISTROS AS e
                     ON e.ESTADO_REGISTRO = r.ESTADO_REGISTRO
            ORDER BY r.ID_ROL
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- 1: ROL PERMISOS
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 1001) = 0
                    THROW 51003, N'Permiso insuficiente.', 1;
                SELECT ID_PERMISO AS id
                FROM   SEC.ROL_PERMISO
                WHERE  ID_ROL = @LIROL;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO

/*
 PROCEDIMIENTO : INV.CON_CONFIGURACION
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE [INV].[CON_CONFIGURACION]
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LSCODGRU        NVARCHAR (50)=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    -- 3: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 3
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 1101) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   p.ID_PARAMETRO_VALOR AS id,
                     p.VALOR_TEXTO AS name,
                     t.NOMBRE_GRUPO AS family,
                     p.ID_PARAMETRO_TIPO AS groupId,
                     p.VALOR_CODIGO AS code,
                     e.DESCRIPCION AS status
            FROM     SYST.PARAMETRO_VALOR AS p
                     INNER JOIN
                     SYST.PARAMETRO_TIPO AS t
                     ON t.ID_PARAMETRO_TIPO = p.ID_PARAMETRO_TIPO
                     INNER JOIN
                     SYST.ESTADO_REGISTROS AS e
                     ON e.ESTADO_REGISTRO = p.ESTADO_REGISTRO
            ORDER BY p.ID_PARAMETRO_VALOR
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- 1: CONFIGURACION GRUPOS
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 1101) = 0
                    THROW 51003, N'No tienes acceso a Configuración.', 1;
                SELECT   ID_PARAMETRO_TIPO AS id,
                         CODIGO_GRUPO AS code,
                         NOMBRE_GRUPO AS name
                FROM     SYST.PARAMETRO_TIPO
                WHERE    SEC.fnTienePermiso(@LIUSUARI, 1101) = 1
                ORDER BY ID_PARAMETRO_TIPO;
                RETURN;
            END
        -- 2: CONFIGURACION LISTAR
        IF @LITIPSQL = 2
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 1101) = 0
                    THROW 51003, N'No tienes acceso a Configuración.', 1;
                IF @LIOFFSET < 0
                   OR @LIOFFSET > 1000000
                   OR @LITOMAR < 1
                   OR @LITOMAR > 11
                    THROW 51002, N'Paginación inválida.', 1;
                IF @LSCODGRU IS NOT NULL
                   AND NOT EXISTS (SELECT 1
                                   FROM   SYST.PARAMETRO_TIPO
                                   WHERE  CODIGO_GRUPO = @LSCODGRU)
                    THROW 51002, N'Selecciona un grupo disponible.', 1;
                SELECT   p.ID_PARAMETRO_VALOR AS id,
                         p.VALOR_TEXTO AS name,
                         t.NOMBRE_GRUPO AS family,
                         p.ID_PARAMETRO_TIPO AS groupId,
                         t.CODIGO_GRUPO AS groupCode,
                         p.VALOR_CODIGO AS code,
                         e.DESCRIPCION AS status
                FROM     SYST.PARAMETRO_VALOR AS p
                         INNER JOIN
                         SYST.PARAMETRO_TIPO AS t
                         ON t.ID_PARAMETRO_TIPO = p.ID_PARAMETRO_TIPO
                         INNER JOIN
                         SYST.ESTADO_REGISTROS AS e
                         ON e.ESTADO_REGISTRO = p.ESTADO_REGISTRO
                WHERE    (@LSCODGRU IS NULL
                          OR t.CODIGO_GRUPO = @LSCODGRU)
                         AND SEC.fnTienePermiso(@LIUSUARI, 1101) = 1
                ORDER BY p.ID_PARAMETRO_VALOR
                OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
IF OBJECT_ID(N'AUD.CON_EVENTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE AUD.CON_EVENTO AS RETURN;');
GO

/*
 PROCEDIMIENTO : AUD.CON_EVENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE AUD.CON_EVENTO
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 1
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 1201) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   a.ID_EVENTO AS id,
                     u.NOMBRE AS name,
                     a.MODULO AS moduleId,
                     a.ACCION AS actionId,
                     a.ID_REGISTRO AS recordId,
                     a.FECHA AS date,
                     a.DETALLE AS detail
            FROM     AUD.EVENTO AS a
                     INNER JOIN
                     SEC.USUARIO AS u
                     ON u.ID_USUARIO = a.ID_USUARIO
            ORDER BY a.ID_EVENTO DESC
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
END
GO

/*
 PROCEDIMIENTO : INV.CON_PROVEEDOR
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE [INV].[CON_PROVEEDOR]
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LSDOCUME        NVARCHAR (30)=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    -- 2: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 2
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 1301) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   t.ID_TERCERO AS id,
                     t.NOMBRE AS name,
                     t.DOCUMENTO AS document,
                     t.CONTACTO AS contact,
                     t.CORREO AS email,
                     t.TELEFONO AS phone,
                     t.DIRECCION AS address,
                     t.ESTADO_REGISTRO AS stateId,
                     e.DESCRIPCION AS status
            FROM     INV.TERCERO AS t
                     INNER JOIN
                     SYST.ESTADO_REGISTROS AS e
                     ON e.ESTADO_REGISTRO = t.ESTADO_REGISTRO
            WHERE    t.ESTADO_REGISTRO <> 2
            ORDER BY t.NOMBRE, t.ID_TERCERO
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- 1: PROVEEDOR POR DOCUMENTO
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 1301) = 0
                   AND SEC.fnTienePermiso(@LIUSUARI, 1402) = 0
                    THROW 51003, N'No tiene permiso para consultar proveedores.', 1;
                IF NULLIF (LTRIM(RTRIM(@LSDOCUME)), N'') IS NULL
                    THROW 51002, N'RUC / identificación inválido.', 1;
                SELECT ID_TERCERO AS id,
                       NOMBRE AS name,
                       DOCUMENTO AS document,
                       CONTACTO AS contact,
                       CORREO AS email,
                       TELEFONO AS phone,
                       DIRECCION AS address,
                       ESTADO_REGISTRO AS stateId
                FROM   INV.TERCERO
                WHERE  DOCUMENTO = LTRIM(RTRIM(@LSDOCUME));
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO

/*
 PROCEDIMIENTO : INV.CON_INGRESO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE [INV].[CON_INGRESO]
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LIIDREGI        INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    -- 4: LISTADO AUTORIZADO DE LA ENTIDAD
    IF @LITIPSQL = 4
        BEGIN
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            IF SEC.fnTienePermiso(@LIUSUARI, 1401) = 0
                THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
            SELECT   o.ID_OPERACION AS id,
                     o.CODIGO_INGRESO AS code,
                     o.FECHA AS date,
                     t.DESCRIPCION AS type,
                     o.ID_TIPO_MOVIMIENTO AS typeId,
                     o.ESTADO_REGISTRO AS stateId,
                     p.NOMBRE AS institution,
                     o.ID_TERCERO AS institutionId,
                     o.OBSERVACIONES AS reason,
                     u.NOMBRE AS registeredBy,
                     (SELECT SUM(d.CANTIDAD)
                      FROM   INV.OPERACION_DETALLE AS d
                      WHERE  d.ID_OPERACION = o.ID_OPERACION) AS quantity,
                     (SELECT SUM(d.CANTIDAD * d.VALOR_UNITARIO)
                      FROM   INV.OPERACION_DETALLE AS d
                      WHERE  d.ID_OPERACION = o.ID_OPERACION) AS amount,
                     (SELECT COUNT(*)
                      FROM   DOC.OPERACION_DOCUMENTO AS doc
                      WHERE  doc.ID_OPERACION = o.ID_OPERACION) AS documents
            FROM     INV.OPERACION AS o
                     INNER JOIN
                     INV.TIPO_MOVIMIENTO AS t
                     ON t.ID_TIPO_MOVIMIENTO = o.ID_TIPO_MOVIMIENTO
                     INNER JOIN
                     INV.TERCERO AS p
                     ON p.ID_TERCERO = o.ID_TERCERO
                     INNER JOIN
                     SEC.USUARIO AS u
                     ON u.ID_USUARIO = o.ID_USUARIO
            WHERE    o.ESTADO_REGISTRO <> 2
                     AND (o.ID_USUARIO = @LIUSUARI
                          OR EXISTS (SELECT 1
                                     FROM   SEC.USUARIO_ALCANCE
                                     WHERE  ID_USUARIO = @LIUSUARI
                                            AND ID_UBICACION IS NULL)
                          OR EXISTS (SELECT 1
                                     FROM   INV.OPERACION_DETALLE AS d
                                            INNER JOIN
                                            INV.ACTIVO AS a
                                            ON a.ID_DETALLE_INGRESO = d.ID_DETALLE
                                     WHERE  d.ID_OPERACION = o.ID_OPERACION
                                            AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1))
            ORDER BY o.ID_OPERACION DESC
            OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
            RETURN;
        END
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2, 3)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- 1: OPERACIÓN DEL CONTRATO; 2: OPERACIÓN DEL CONTRATO; 3: OPERACIÓN DEL CONTRATO
        IF @LITIPSQL IN (1, 2, 3)
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 1401) = 0
                    THROW 51003, N'Permiso insuficiente.', 1;
                IF NOT EXISTS (SELECT 1
                               FROM   INV.OPERACION AS o
                               WHERE  o.ID_OPERACION = @LIIDREGI
                                      AND (o.ID_USUARIO = @LIUSUARI
                                           OR EXISTS (SELECT 1
                                                      FROM   SEC.USUARIO_ALCANCE
                                                      WHERE  ID_USUARIO = @LIUSUARI
                                                             AND ID_UBICACION IS NULL)
                                           OR EXISTS (SELECT 1
                                                      FROM   INV.OPERACION_DETALLE AS d
                                                             INNER JOIN
                                                             INV.ACTIVO AS a
                                                             ON a.ID_DETALLE_INGRESO = d.ID_DETALLE
                                                      WHERE  d.ID_OPERACION = o.ID_OPERACION
                                                             AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1)))
                    THROW 51003, N'Ingreso inexistente o fuera de alcance.', 1;
                -- 1: OPERACIÓN DEL CONTRATO
                IF @LITIPSQL = 1
                    SELECT   d.ID_DETALLE AS id,
                             i.DESCRIPCION AS name,
                             d.CANTIDAD AS quantity,
                             d.VALOR_UNITARIO AS unitPrice,
                             (SELECT COUNT(*)
                              FROM   INV.ACTIVO AS a
                              WHERE  a.ID_DETALLE_INGRESO = d.ID_DETALLE) AS registered
                    FROM     INV.OPERACION_DETALLE AS d
                             INNER JOIN
                             INV.ITEM AS i
                             ON i.ID_ITEM = d.ID_ITEM
                    WHERE    d.ID_OPERACION = @LIIDREGI
                    ORDER BY d.ID_DETALLE;
                ELSE
                    -- 2: OPERACIÓN DEL CONTRATO
                    IF @LITIPSQL = 2
                        SELECT   doc.ID_DOCUMENTO AS id,
                                 doc.NUMERO AS number,
                                 p.VALOR_TEXTO AS type,
                                 doc.FECHA AS date
                        FROM     DOC.OPERACION_DOCUMENTO AS od
                                 INNER JOIN
                                 DOC.DOCUMENTO AS doc
                                 ON doc.ID_DOCUMENTO = od.ID_DOCUMENTO
                                 INNER JOIN
                                 SYST.PARAMETRO_VALOR AS p
                                 ON p.ID_PARAMETRO_VALOR = doc.ID_TIPO_DOCUMENTO
                        WHERE    od.ID_OPERACION = @LIIDREGI
                        ORDER BY doc.ID_DOCUMENTO;
                    ELSE
                        -- 3: OPERACIÓN DEL CONTRATO
                        IF @LITIPSQL = 3
                            SELECT   a.ID_ACTIVO AS id,
                                     a.CODIGO_PATRIMONIAL AS code,
                                     a.TOKEN_QR AS token,
                                     COALESCE (a.NOMBRE_PRODUCTO, i.DESCRIPCION) AS name,
                                     i.MARCA AS brand,
                                     i.MODELO AS model,
                                     a.NUMERO_SERIE AS serial,
                                     a.ESTADO_REGISTRO AS stateId,
                                     e.DESCRIPCION AS status,
                                     INV.fnRutaUbicacion(a.ID_UBICACION_ACTUAL) AS location,
                                     INV.fnBloqueoAnulacionActivo(a.ID_ACTIVO) AS blockReason
                            FROM     INV.ACTIVO AS a
                                     INNER JOIN
                                     INV.OPERACION_DETALLE AS d
                                     ON d.ID_DETALLE = a.ID_DETALLE_INGRESO
                                     INNER JOIN
                                     INV.ITEM AS i
                                     ON i.ID_ITEM = a.ID_ITEM
                                     INNER JOIN
                                     SYST.ESTADO_REGISTROS AS e
                                     ON e.ESTADO_REGISTRO = a.ESTADO_REGISTRO
                            WHERE    d.ID_OPERACION = @LIIDREGI
                                     AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1
                            ORDER BY a.ID_ACTIVO;
                        ELSE
                            THROW 51002, N'Vista de ingreso inválida.', 1;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
IF OBJECT_ID(N'INV.SQL_PRODUCTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_PRODUCTO AS RETURN;');
GO

/*
 PROCEDIMIENTO : INV.SQL_PRODUCTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.SQL_PRODUCTO
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LXDATOSX        XML=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: GUARDAR MODELO DE PRODUCTO
    IF @LITIPSQL IN (1)
        BEGIN
            DECLARE @LIACCION AS INT = CASE @LITIPSQL WHEN 1 THEN 202 END;
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            SET NOCOUNT ON;
            SET XACT_ABORT ON;
            IF @LXDATOSX IS NULL
               OR @LXDATOSX.value('count(/request)', 'int') <> 1
                THROW 51002, N'Payload inválido.', 1;
            DECLARE @LIPERMIS_REG AS INT = CASE WHEN @LIACCION = 202 THEN 302 WHEN @LIACCION = 703 THEN 1302 WHEN @LIACCION = 704 THEN 1402 WHEN @LIACCION IN (1103, 1104) THEN 1102 ELSE @LIACCION END;
            IF SEC.fnTienePermiso(@LIUSUARI, @LIPERMIS_REG) = 0
                THROW 51003, N'Permiso insuficiente.', 1;
            DECLARE @LIIDREGI_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/id/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIACTIVO_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/assetId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIUBICAC_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LSNOMBRE_REG AS NVARCHAR (200) = NULLIF (@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(4000)'), N''), @LINUEVO_REG AS BIGINT, @LITIPS01_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/typeId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LITERCER_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
            IF @LIIDREGI_REG IS NOT NULL
               AND @LIACCION IN (202, 502, 703)
               AND SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                THROW 51003, N'Editar registros está reservado al Administrador.', 1;
            BEGIN TRY
                BEGIN TRANSACTION;
                IF @LIACCION IN (202)
                    BEGIN
                        IF NOT EXISTS (SELECT 1
                                       FROM   INV.FAMILIA_PRODUCTO
                                       WHERE  ID_FAMILIA = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/familyId/text())[1]', 'nvarchar(4000)'), N'') AS INT)
                                              AND ESTADO_REGISTRO = 1)
                            THROW 51002, N'Tipo de producto inválido.', 1;
                        IF @LIIDREGI_REG IS NOT NULL
                           AND EXISTS (SELECT 1
                                       FROM   INV.ACTIVO
                                       WHERE  ID_ITEM = @LIIDREGI_REG)
                           AND (SELECT ID_FAMILIA
                                FROM   INV.ITEM
                                WHERE  ID_ITEM = @LIIDREGI_REG) <> TRY_CAST (@LXDATOSX.value('(/request/familyId/text())[1]', 'nvarchar(20)') AS INT)
                            THROW 51002, N'El modelo ya tiene activos; su tipo no puede cambiar.', 1;
                        IF @LIIDREGI_REG IS NULL
                            BEGIN
                                INSERT  INV.ITEM (DESCRIPCION, MARCA, MODELO, ID_FAMILIA, CREACION_USUARIO)
                                VALUES          (@LSNOMBRE_REG, NULLIF (@LXDATOSX.value('(/request/brand/text())[1]', 'nvarchar(4000)'), N''), NULLIF (@LXDATOSX.value('(/request/model/text())[1]', 'nvarchar(4000)'), N''), NULLIF (@LXDATOSX.value('(/request/familyId/text())[1]', 'nvarchar(4000)'), N''), @LIUSUARI);
                                SET @LINUEVO_REG = SCOPE_IDENTITY();
                            END
                        ELSE
                            BEGIN
                                UPDATE INV.ITEM
                                SET    DESCRIPCION = @LSNOMBRE_REG,
                                       MARCA       = NULLIF (@LXDATOSX.value('(/request/brand/text())[1]', 'nvarchar(4000)'), N''),
                                       MODELO      = NULLIF (@LXDATOSX.value('(/request/model/text())[1]', 'nvarchar(4000)'), N''),
                                       ID_FAMILIA  = NULLIF (@LXDATOSX.value('(/request/familyId/text())[1]', 'nvarchar(4000)'), N'')
                                WHERE  ID_ITEM = @LIIDREGI_REG;
                                IF @@ROWCOUNT = 0
                                    THROW 51004, N'Producto inexistente.', 1;
                                SET @LINUEVO_REG = @LIIDREGI_REG;
                            END
                    END
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                VALUES            (@LIUSUARI, @LIPERMIS_REG / 10, @LIACCION, @LINUEVO_REG);
                COMMIT TRANSACTION;
                SET @LINUMRES = @LINUEVO_REG;
                IF @LBDEVOLV = 1
                    SELECT @LINUEVO_REG AS id;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0
                    ROLLBACK;
                THROW;
            END CATCH
            RETURN;
        END
END
GO

/*
 PROCEDIMIENTO : INV.SQL_ACTIVO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE [INV].[SQL_ACTIVO]
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LIACTIVO        INT=NULL,
    @LXDATOSX        XML=NULL,
    @LSNOMBRE        NVARCHAR (200)=NULL,
    @LSANTERI        NVARCHAR (200)=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    -- 1: REGISTRAR UNIDAD
    IF @LITIPSQL IN (1)
        BEGIN
            DECLARE @LIACCION AS INT = CASE @LITIPSQL WHEN 1 THEN 302 END;
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            SET NOCOUNT ON;
            SET XACT_ABORT ON;
            IF @LXDATOSX IS NULL
               OR @LXDATOSX.value('count(/request)', 'int') <> 1
                THROW 51002, N'Payload inválido.', 1;
            DECLARE @LIPERMIS_REG AS INT = CASE WHEN @LIACCION = 202 THEN 302 WHEN @LIACCION = 703 THEN 1302 WHEN @LIACCION = 704 THEN 1402 WHEN @LIACCION IN (1103, 1104) THEN 1102 ELSE @LIACCION END;
            IF SEC.fnTienePermiso(@LIUSUARI, @LIPERMIS_REG) = 0
                THROW 51003, N'Permiso insuficiente.', 1;
            DECLARE @LIIDREGI_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/id/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIACTIVO_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/assetId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIUBICAC_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LSNOMBRE_REG AS NVARCHAR (200) = NULLIF (@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(4000)'), N''), @LINUEVO_REG AS BIGINT, @LITIPS01_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/typeId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LITERCER_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
            IF @LIIDREGI_REG IS NOT NULL
               AND @LIACCION IN (202, 502, 703)
               AND SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                THROW 51003, N'Editar registros está reservado al Administrador.', 1;
            BEGIN TRY
                BEGIN TRANSACTION;
                IF @LIACCION IN (302)
                    BEGIN
                        IF NOT EXISTS (SELECT 1
                                       FROM   SEC.fnUbicaciones(@LIUSUARI)
                                       WHERE  ID_UBICACION = @LIUBICAC_REG)
                            THROW 51003, N'Ubicación fuera de su alcance.', 1;
                        DECLARE @LIDETALL_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/intakeLineId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIITEM_REG AS INT, @LICANTID_REG AS INT, @LIINGR01_REG AS INT;
                        SELECT @LIITEM_REG = d.ID_ITEM,
                               @LICANTID_REG = d.CANTIDAD,
                               @LIINGR01_REG = o.ID_TIPO_MOVIMIENTO
                        FROM   INV.OPERACION_DETALLE AS d WITH (UPDLOCK, HOLDLOCK)
                               INNER JOIN
                               INV.OPERACION AS o WITH (HOLDLOCK)
                               ON o.ID_OPERACION = d.ID_OPERACION
                        WHERE  d.ID_DETALLE = @LIDETALL_REG
                               AND o.ESTADO_REGISTRO = 1
                               AND (o.ID_USUARIO = @LIUSUARI
                                    OR EXISTS (SELECT 1
                                               FROM   SEC.USUARIO_ALCANCE
                                               WHERE  ID_USUARIO = @LIUSUARI
                                                      AND ID_UBICACION IS NULL));
                        IF @LIITEM_REG IS NULL
                            THROW 51002, N'Detalle de ingreso inexistente.', 1;
                        IF (SELECT COUNT(*)
                            FROM   INV.ACTIVO
                            WHERE  ID_DETALLE_INGRESO = @LIDETALL_REG) >= @LICANTID_REG
                            THROW 51009, N'Las unidades del ingreso ya fueron registradas.', 1;
                        DECLARE @LIFAMILI_REG AS INT, @LSPREFIJ_REG AS VARCHAR (16), @LINUMERO_REG AS BIGINT, @LSCODIGO_REG AS VARCHAR (50);
                        SELECT @LIFAMILI_REG = ID_FAMILIA
                        FROM   INV.ITEM
                        WHERE  ID_ITEM = @LIITEM_REG;
                        IF NOT EXISTS (SELECT 1
                                       FROM   INV.CORRELATIVO_TIPO WITH (UPDLOCK, HOLDLOCK)
                                       WHERE  ID_FAMILIA = @LIFAMILI_REG)
                            INSERT  INV.CORRELATIVO_TIPO (ID_FAMILIA, PREFIJO)
                            VALUES                      (@LIFAMILI_REG, 'T' + CONVERT (VARCHAR (10), @LIFAMILI_REG));
                        SELECT @LSPREFIJ_REG = PREFIJO,
                               @LINUMERO_REG = ULTIMO + 1
                        FROM   INV.CORRELATIVO_TIPO WITH (UPDLOCK, HOLDLOCK)
                        WHERE  ID_FAMILIA = @LIFAMILI_REG;
                        UPDATE INV.CORRELATIVO_TIPO
                        SET    ULTIMO = @LINUMERO_REG
                        WHERE  ID_FAMILIA = @LIFAMILI_REG;
                        SET @LSCODIGO_REG = @LSPREFIJ_REG + '-' + CASE WHEN @LINUMERO_REG < 1000000 THEN RIGHT('000000' + CONVERT (VARCHAR (20), @LINUMERO_REG), 6) ELSE CONVERT (VARCHAR (20), @LINUMERO_REG) END;
                        INSERT  INV.ACTIVO (CODIGO_PATRIMONIAL, NUMERO_SERIE, ID_ITEM, ID_DETALLE_INGRESO, ID_UBICACION_ACTUAL, ID_RESPONSABLE)
                        VALUES            (@LSCODIGO_REG, NULLIF (NULLIF (@LXDATOSX.value('(/request/serial/text())[1]', 'nvarchar(4000)'), N''), ''), @LIITEM_REG, @LIDETALL_REG, @LIUBICAC_REG, NULLIF (@LXDATOSX.value('(/request/responsibleId/text())[1]', 'nvarchar(4000)'), N''));
                        SET @LINUEVO_REG = SCOPE_IDENTITY();
                        IF EXISTS (SELECT 1
                                   FROM   (SELECT x.n.value('(id/text())[1]', 'int') AS id,
                                                  x.n.value('(value/text())[1]', 'nvarchar(500)') AS value
                                           FROM   @LXDATOSX.nodes('/request/specifications/item') AS x(n)) AS s
                                          LEFT OUTER JOIN
                                          INV.FAMILIA_ESPECIFICACION AS c
                                          ON c.ID_ESPECIFICACION = s.id
                                             AND c.ID_FAMILIA = (SELECT ID_FAMILIA
                                                                 FROM   INV.ITEM
                                                                 WHERE  ID_ITEM = @LIITEM_REG)
                                          LEFT OUTER JOIN
                                          INV.ESPECIFICACION_TECNICA AS e
                                          ON e.ID_ESPECIFICACION = s.id
                                   WHERE  c.ID_ESPECIFICACION IS NULL
                                          OR NULLIF (LTRIM(RTRIM(s.value)), '') IS NULL
                                          OR (e.TIPO_DATO = 2
                                              AND TRY_CAST (s.value AS DECIMAL (20, 6)) IS NULL)
                                          OR (e.TIPO_DATO = 3
                                              AND s.value NOT IN ('0', '1'))
                                          OR (e.TIPO_DATO = 4
                                              AND TRY_CAST (s.value AS DATE) IS NULL))
                            THROW 51002, N'Especificación incompatible o valor inválido.', 1;
                        INSERT INV.ACTIVO_ESPECIFICACION
                        SELECT @LINUEVO_REG,
                               id,
                               value
                        FROM   (SELECT x.n.value('(id/text())[1]', 'int') AS id,
                                       x.n.value('(value/text())[1]', 'nvarchar(500)') AS value
                                FROM   @LXDATOSX.nodes('/request/specifications/item') AS x(n)) AS s;
                        IF EXISTS (SELECT 1
                                   FROM   INV.FAMILIA_ESPECIFICACION AS c
                                          INNER JOIN
                                          INV.ITEM AS i
                                          ON i.ID_ITEM = @LIITEM_REG
                                             AND i.ID_FAMILIA = c.ID_FAMILIA
                                   WHERE  c.OBLIGATORIO = 1
                                          AND NOT EXISTS (SELECT 1
                                                          FROM   INV.ACTIVO_ESPECIFICACION AS s
                                                          WHERE  s.ID_ACTIVO = @LINUEVO_REG
                                                                 AND s.ID_ESPECIFICACION = c.ID_ESPECIFICACION))
                            THROW 51002, N'Complete las especificaciones obligatorias.', 1;
                        INSERT INV.KARDEX_MOVIMIENTO (ID_ACTIVO, ID_TIPO_MOVIMIENTO, ID_UBICACION_DESTINO, DESTINO_HISTORICO, ID_USUARIO_EJECUTA, ID_ESTADO_EVENTO, OBSERVACIONES)
                        SELECT @LINUEVO_REG,
                               @LIINGR01_REG,
                               @LIUBICAC_REG,
                               INV.fnRutaUbicacion(@LIUBICAC_REG),
                               @LIUSUARI,
                               203,
                               N'Registro de unidad física'
                        FROM   INV.UBICACION
                        WHERE  ID_UBICACION = @LIUBICAC_REG;
                    END
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                VALUES            (@LIUSUARI, @LIPERMIS_REG / 10, @LIACCION, @LINUEVO_REG);
                COMMIT TRANSACTION;
                SET @LINUMRES = @LINUEVO_REG;
                IF @LBDEVOLV = 1
                    SELECT @LINUEVO_REG AS id;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0
                    ROLLBACK;
                THROW;
            END CATCH
            RETURN;
        END
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (2, 3, 4)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- 2: ACTIVO EDITAR
        IF @LITIPSQL = 2
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 302) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                    THROW 51003, N'No tienes acceso a la edición de equipos.', 1;
                DECLARE @LGCLAVE AS UNIQUEIDENTIFIER = TRY_CAST (@LXDATOSX.value('(/request/editKey/text())[1]', 'nvarchar(50)') AS UNIQUEIDENTIFIER), @LSVERSIO AS VARCHAR (20) = @LXDATOSX.value('(/request/expectedVersion/text())[1]', 'varchar(20)'), @LSVALORV AS VARCHAR (20) = NULLIF (@LXDATOSX.value('(/request/expectedValuationVersion/text())[1]', 'varchar(20)'), ''), @LSNOMB01 AS NVARCHAR (200) = LTRIM(RTRIM(@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(200)'))), @LSMARCA AS NVARCHAR (80) = NULLIF (LTRIM(RTRIM(@LXDATOSX.value('(/request/brand/text())[1]', 'nvarchar(80)'))), N''), @LSMODELO AS NVARCHAR (80) = NULLIF (LTRIM(RTRIM(@LXDATOSX.value('(/request/model/text())[1]', 'nvarchar(80)'))), N''), @LSSERIE AS NVARCHAR (100) = NULLIF (LTRIM(RTRIM(@LXDATOSX.value('(/request/serial/text())[1]', 'nvarchar(100)'))), N''), @LIFAMILI AS INT = TRY_CAST (@LXDATOSX.value('(/request/familyId/text())[1]', 'nvarchar(20)') AS INT), @LIUBICAC AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(20)'), N'') AS INT), @LIRESPON AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/responsibleId/text())[1]', 'nvarchar(20)'), N'') AS INT), @LIESTADO AS INT = TRY_CAST (@LXDATOSX.value('(/request/stateId/text())[1]', 'nvarchar(20)') AS INT), @LDADQUIS AS DATE = TRY_CAST (@LXDATOSX.value('(/request/acquisitionDate/text())[1]', 'nvarchar(30)') AS DATE), @LSMOTIVO AS NVARCHAR (500) = LTRIM(RTRIM(@LXDATOSX.value('(/request/reason/text())[1]', 'nvarchar(500)'))), @LVVERSIO AS VARBINARY (8), @LVVERS01 AS VARBINARY (8), @LVACTUAL AS VARBINARY (8), @LVACTU01 AS VARBINARY (8), @LIPRODUC AS INT, @LIPROD01 AS INT, @LIFAMI01 AS INT, @LSMARCAA AS NVARCHAR (80), @LSMODE01 AS NVARCHAR (80), @LSSERIEA AS NVARCHAR (200), @LIUBIC01 AS INT, @LIESTA01 AS INT, @LXANTES AS XML, @LXDESPUE AS XML, @LILOCK AS INT, @LSRECURS AS NVARCHAR (255);
                SET @LVVERSIO = TRY_CONVERT (VARBINARY (8), @LSVERSIO, 2);
                SET @LVVERS01 = TRY_CONVERT (VARBINARY (8), @LSVALORV, 2);
                IF @LGCLAVE IS NULL
                   OR LEN(@LSVERSIO) <> 16
                   OR @LVVERSIO IS NULL
                   OR (@LSVALORV IS NOT NULL
                       AND (LEN(@LSVALORV) <> 16
                            OR @LVVERS01 IS NULL))
                   OR NULLIF (@LSNOMB01, N'') IS NULL
                   OR NULLIF (@LSMOTIVO, N'') IS NULL
                   OR @LIFAMILI IS NULL
                   OR @LIESTADO IS NULL
                   OR @LDADQUIS IS NULL
                   OR @LXDATOSX.exist('/request/specifications') = 0
                    THROW 51002, N'Completa los datos del equipo y el motivo del cambio.', 1;
                IF @LXDATOSX.exist('/request/code') = 1
                   OR @LXDATOSX.exist('/request/token') = 1
                   OR @LXDATOSX.exist('/request/id') = 1
                    THROW 51002, N'El código patrimonial y la identidad del equipo se conservan.', 1;
                DECLARE @LTSPEC TABLE (
                    id    INT            NOT NULL PRIMARY KEY,
                    valor NVARCHAR (500) NOT NULL);
                IF EXISTS (SELECT   id
                           FROM     (SELECT n.value('(id/text())[1]', 'int') AS id
                                     FROM   @LXDATOSX.nodes('/request/specifications/item') AS x(n)) AS specs
                           GROUP BY id
                           HAVING   COUNT(*) > 1)
                    THROW 51002, N'No repitas características.', 1;
                INSERT @LTSPEC
                SELECT n.value('(id/text())[1]', 'int'),
                       LTRIM(RTRIM(n.value('(value/text())[1]', 'nvarchar(500)')))
                FROM   @LXDATOSX.nodes('/request/specifications/item') AS x(n);
                IF EXISTS (SELECT 1
                           FROM   @LTSPEC
                           WHERE  valor = N'')
                    THROW 51002, N'Completa las características indicadas.', 1;
                BEGIN TRY
                    BEGIN TRANSACTION;
                    EXECUTE @LILOCK = sys.sp_getapplock @Resource = N'GUI_SEGURIDAD', @LockMode = 'Shared', @LockOwner = 'Transaction', @LockTimeout = 10000;
                    IF @LILOCK < 0
                        THROW 51009, N'Los permisos se están actualizando. Inténtalo de nuevo.', 1;
                    IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                       OR SEC.fnTienePermiso(@LIUSUARI, 302) = 0
                       OR SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                        THROW 51003, N'No tienes acceso a la edición de equipos.', 1;
                    SET @LSRECURS = N'ACTIVO_EDICION:' + CONVERT (NVARCHAR (20), @LIACTIVO);
                    EXECUTE @LILOCK = sys.sp_getapplock @Resource = @LSRECURS, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
                    IF @LILOCK < 0
                        THROW 51009, N'El equipo se está actualizando. Inténtalo de nuevo.', 1;
                    SELECT @LVACTUAL = a.VERSION,
                           @LIPRODUC = a.ID_ITEM,
                           @LIFAMI01 = i.ID_FAMILIA,
                           @LSMARCAA = i.MARCA,
                           @LSMODE01 = i.MODELO,
                           @LSSERIEA = a.NUMERO_SERIE,
                           @LIUBIC01 = a.ID_UBICACION_ACTUAL,
                           @LIESTA01 = a.ESTADO_REGISTRO
                    FROM   INV.ACTIVO AS a WITH (UPDLOCK, HOLDLOCK)
                           INNER JOIN
                           INV.ITEM AS i
                           ON i.ID_ITEM = a.ID_ITEM
                    WHERE  a.ID_ACTIVO = @LIACTIVO
                           AND a.ESTADO_REGISTRO <> 2
                           AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1;
                    IF @LVACTUAL IS NULL
                        THROW 51003, N'No encontramos el equipo dentro de tu acceso.', 1;
                    SET @LIPROD01 = @LIPRODUC;
                    IF EXISTS (SELECT 1
                               FROM   INV.ACTIVO_EDICION
                               WHERE  CLAVE = @LGCLAVE)
                        BEGIN
                            IF NOT EXISTS (SELECT 1
                                           FROM   INV.ACTIVO_EDICION
                                           WHERE  CLAVE = @LGCLAVE
                                                  AND ID_ACTIVO = @LIACTIVO
                                                  AND ID_USUARIO = @LIUSUARI
                                                  AND CONVERT (NVARCHAR (MAX), SOLICITUD) = CONVERT (NVARCHAR (MAX), @LXDATOSX))
                                THROW 51009, N'Este intento corresponde a otra actualización.', 1;
                            COMMIT TRANSACTION;
                            RETURN;
                        END
                    SELECT @LVACTU01 = VERSION_EDICION
                    FROM   INV.ACTIVO_VALORACION WITH (UPDLOCK, HOLDLOCK)
                    WHERE  ID_ACTIVO = @LIACTIVO;
                    IF @LVACTUAL <> @LVVERSIO
                       OR (@LVACTU01 IS NULL
                           AND @LVVERS01 IS NOT NULL)
                       OR (@LVACTU01 IS NOT NULL
                           AND (@LVVERS01 IS NULL
                                OR @LVACTU01 <> @LVVERS01))
                        THROW 51009, N'Los datos cambiaron en otra sesión. Recarga la ficha antes de guardar.', 1;
                    IF @LIESTADO <> @LIESTA01
                       OR ISNULL(@LIUBICAC, -1) <> ISNULL(@LIUBIC01, -1)
                        THROW 51002, N'Para cambiar la ubicación o el estado, registra un movimiento del equipo.', 1;
                    IF @LIRESPON IS NOT NULL
                       AND NOT EXISTS (SELECT 1
                                       FROM   SEC.USUARIO
                                       WHERE  ID_USUARIO = @LIRESPON
                                              AND ESTADO_REGISTRO = 1)
                        THROW 51002, N'Selecciona un responsable activo.', 1;
                    IF NOT EXISTS (SELECT 1
                                   FROM   INV.FAMILIA_PRODUCTO
                                   WHERE  ID_FAMILIA = @LIFAMILI
                                          AND ESTADO_REGISTRO = 1)
                        THROW 51002, N'Selecciona un tipo de equipo disponible.', 1;
                    IF ISNULL(@LSSERIE, N'') <> ISNULL(@LSSERIEA, N'')
                       AND @LSSERIE IS NOT NULL
                       AND EXISTS (SELECT 1
                                   FROM   INV.ACTIVO WITH (UPDLOCK, HOLDLOCK)
                                   WHERE  NUMERO_SERIE = @LSSERIE
                                          AND ID_ACTIVO <> @LIACTIVO
                                          AND ESTADO_REGISTRO <> 2)
                        THROW 51009, N'Ya existe otro equipo con esa serie.', 1;
                    IF EXISTS (SELECT 1
                               FROM   @LTSPEC AS s
                               WHERE  NOT EXISTS (SELECT 1
                                                  FROM   INV.FAMILIA_ESPECIFICACION AS f
                                                  WHERE  f.ID_FAMILIA = @LIFAMILI
                                                         AND f.ID_ESPECIFICACION = s.id)
                                      AND NOT (@LIFAMILI = @LIFAMI01
                                               AND EXISTS (SELECT 1
                                                           FROM   INV.ACTIVO_ESPECIFICACION AS a
                                                           WHERE  a.ID_ACTIVO = @LIACTIVO
                                                                  AND a.ID_ESPECIFICACION = s.id)))
                        THROW 51002, N'Las características no corresponden al tipo seleccionado.', 1;
                    IF EXISTS (SELECT 1
                               FROM   INV.FAMILIA_ESPECIFICACION AS f
                               WHERE  f.ID_FAMILIA = @LIFAMILI
                                      AND f.OBLIGATORIO = 1
                                      AND NOT EXISTS (SELECT 1
                                                      FROM   @LTSPEC AS s
                                                      WHERE  s.id = f.ID_ESPECIFICACION))
                        THROW 51002, N'Completa las características obligatorias.', 1;
                    IF EXISTS (SELECT 1
                               FROM   @LTSPEC AS s
                                      INNER JOIN
                                      INV.ESPECIFICACION_TECNICA AS e
                                      ON e.ID_ESPECIFICACION = s.id
                               WHERE  (e.TIPO_DATO = 2
                                       AND TRY_CAST (s.valor AS DECIMAL (38, 10)) IS NULL)
                                      OR (e.TIPO_DATO = 3
                                          AND s.valor NOT IN (N'0', N'1'))
                                      OR (e.TIPO_DATO = 4
                                          AND TRY_CAST (s.valor AS DATE) IS NULL))
                        THROW 51002, N'Revisa el formato de las características.', 1;
                    SET @LXANTES = (SELECT a.*,
                                           i.MARCA,
                                           i.MODELO,
                                           i.ID_FAMILIA,
                                           (SELECT   s.ID_ESPECIFICACION AS id,
                                                     s.VALOR_TEXTO AS value
                                            FROM     INV.ACTIVO_ESPECIFICACION AS s
                                            WHERE    s.ID_ACTIVO = @LIACTIVO
                                            ORDER BY s.ID_ESPECIFICACION
                                            FOR      XML PATH ('item'), ROOT ('specifications'), TYPE),
                                           (SELECT v.*
                                            FROM   INV.ACTIVO_VALORACION AS v
                                            WHERE  v.ID_ACTIVO = @LIACTIVO
                                            FOR    XML PATH ('valuation'), BINARY BASE64, TYPE)
                                    FROM   INV.ACTIVO AS a
                                           INNER JOIN
                                           INV.ITEM AS i
                                           ON i.ID_ITEM = a.ID_ITEM
                                    WHERE  a.ID_ACTIVO = @LIACTIVO
                                    FOR    XML PATH ('asset'), BINARY BASE64, TYPE);
                    IF @LIFAMILI <> @LIFAMI01
                       OR ISNULL(@LSMARCA, N'') <> ISNULL(@LSMARCAA, N'')
                       OR ISNULL(@LSMODELO, N'') <> ISNULL(@LSMODE01, N'')
                        BEGIN
                            INSERT  INV.ITEM (DESCRIPCION, MARCA, MODELO, ID_FAMILIA, CREACION_USUARIO)
                            VALUES          (@LSNOMB01, @LSMARCA, @LSMODELO, @LIFAMILI, @LIUSUARI);
                            SET @LIPRODUC = SCOPE_IDENTITY();
                            IF EXISTS (SELECT 1
                                       FROM   DOC.FOTO_PRODUCTO AS f
                                       WHERE  f.ID_ITEM = @LIPROD01
                                              AND f.ESTADO_REGISTRO = 1
                                              AND NOT EXISTS (SELECT 1
                                                              FROM   GUI_BF.dbo.FOTO_PRODUCTO_BINARIO AS b
                                                              WHERE  b.ID_FOTO = f.ID_FOTO))
                                THROW 51002, N'No pudimos conservar una foto del equipo. Revisa sus archivos antes de guardar.', 1;
                            DECLARE @LTFOTOS TABLE (
                                origen  UNIQUEIDENTIFIER PRIMARY KEY,
                                destino UNIQUEIDENTIFIER NOT NULL);
                            INSERT @LTFOTOS
                            SELECT ID_FOTO,
                                   NEWID()
                            FROM   DOC.FOTO_PRODUCTO
                            WHERE  ID_ITEM = @LIPROD01
                                   AND ESTADO_REGISTRO = 1;
                            INSERT GUI_BF.dbo.FOTO_PRODUCTO_BINARIO (ID_FOTO, CONTENIDO, MINIATURA, FECHA)
                            SELECT m.destino,
                                   b.CONTENIDO,
                                   b.MINIATURA,
                                   SYSUTCDATETIME()
                            FROM   @LTFOTOS AS m
                                   INNER JOIN
                                   GUI_BF.dbo.FOTO_PRODUCTO_BINARIO AS b
                                   ON b.ID_FOTO = m.origen;
                            INSERT DOC.FOTO_PRODUCTO (ID_FOTO, ID_ITEM, ID_USUARIO, NOMBRE, SHA256, TAMANO, TAMANO_MINIATURA, ANCHO, ALTO, PRINCIPAL, ESTADO_REGISTRO, FECHA)
                            SELECT m.destino,
                                   @LIPRODUC,
                                   @LIUSUARI,
                                   f.NOMBRE,
                                   f.SHA256,
                                   f.TAMANO,
                                   f.TAMANO_MINIATURA,
                                   f.ANCHO,
                                   f.ALTO,
                                   f.PRINCIPAL,
                                   1,
                                   SYSUTCDATETIME()
                            FROM   @LTFOTOS AS m
                                   INNER JOIN
                                   DOC.FOTO_PRODUCTO AS f
                                   ON f.ID_FOTO = m.origen;
                        END
                    UPDATE INV.ACTIVO
                    SET    NOMBRE_PRODUCTO   = @LSNOMB01,
                           ID_ITEM           = @LIPRODUC,
                           NUMERO_SERIE      = @LSSERIE,
                           ID_RESPONSABLE    = @LIRESPON,
                           FECHA_ADQUISICION = @LDADQUIS
                    WHERE  ID_ACTIVO = @LIACTIVO;
                    DELETE INV.ACTIVO_ESPECIFICACION
                    WHERE  ID_ACTIVO = @LIACTIVO;
                    INSERT INV.ACTIVO_ESPECIFICACION (ID_ACTIVO, ID_ESPECIFICACION, VALOR_TEXTO)
                    SELECT @LIACTIVO,
                           id,
                           valor
                    FROM   @LTSPEC;
                    IF @LXDATOSX.exist('/request/valuation') = 1
                        BEGIN
                            DECLARE @LICATEGO AS INT = TRY_CAST (@LXDATOSX.value('(/request/valuation/accountingCategoryId/text())[1]', 'nvarchar(20)') AS INT), @LNPRECIO AS DECIMAL (18, 2) = TRY_CAST (@LXDATOSX.value('(/request/valuation/unitPrice/text())[1]', 'nvarchar(50)') AS DECIMAL (18, 2)), @LNRESIDU AS DECIMAL (18, 2) = TRY_CAST (@LXDATOSX.value('(/request/valuation/residualValue/text())[1]', 'nvarchar(50)') AS DECIMAL (18, 2)), @LBDEPREC AS BIT = TRY_CAST (@LXDATOSX.value('(/request/valuation/depreciable/text())[1]', 'varchar(8)') AS BIT), @LIMESES AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/valuation/usefulLifeMonths/text())[1]', 'nvarchar(20)'), N'') AS INT), @LSFECHAT AS NVARCHAR (30) = NULLIF (@LXDATOSX.value('(/request/valuation/availableForUseDate/text())[1]', 'nvarchar(30)'), N''), @LDFECHAU AS DATE;
                            SET @LDFECHAU = TRY_CAST (@LSFECHAT AS DATE);
                            IF @LNPRECIO IS NULL
                               OR @LNPRECIO NOT BETWEEN 0 AND 999999999999.99
                               OR @LNRESIDU IS NULL
                               OR @LNRESIDU NOT BETWEEN 0 AND @LNPRECIO
                               OR @LBDEPREC IS NULL
                               OR (@LBDEPREC = 1
                                   AND (@LIMESES IS NULL
                                        OR @LIMESES NOT BETWEEN 1 AND 1200))
                               OR (@LBDEPREC = 0
                                   AND @LIMESES IS NOT NULL)
                               OR (@LSFECHAT IS NOT NULL
                                   AND @LDFECHAU IS NULL)
                               OR @LDFECHAU < @LDADQUIS
                                THROW 51002, N'Revisa precio, residual, vida útil y fecha de puesta en uso.', 1;
                            IF NOT EXISTS (SELECT 1
                                           FROM   INV.POLITICA_DEPRECIACION
                                           WHERE  ID_CATEGORIA = @LICATEGO)
                                THROW 51002, N'Selecciona una categoría contable.', 1;
                            IF @LVACTU01 IS NULL
                                INSERT INV.ACTIVO_VALORACION (ID_ACTIVO, ID_CATEGORIA, CATEGORIA, CUENTA, REVISION, PRECIO, RESIDUAL, DEPRECIABLE, VIDA_MESES, FECHA_USO, ID_USUARIO)
                                SELECT @LIACTIVO,
                                       ID_CATEGORIA,
                                       NOMBRE,
                                       CUENTA,
                                       REVISION,
                                       @LNPRECIO,
                                       @LNRESIDU,
                                       @LBDEPREC,
                                       @LIMESES,
                                       @LDFECHAU,
                                       @LIUSUARI
                                FROM   INV.POLITICA_DEPRECIACION
                                WHERE  ID_CATEGORIA = @LICATEGO;
                            ELSE
                                UPDATE v
                                SET    ID_CATEGORIA   = p.ID_CATEGORIA,
                                       CATEGORIA      = CASE WHEN v.ID_CATEGORIA = p.ID_CATEGORIA THEN v.CATEGORIA ELSE p.NOMBRE END,
                                       CUENTA         = CASE WHEN v.ID_CATEGORIA = p.ID_CATEGORIA THEN v.CUENTA ELSE p.CUENTA END,
                                       REVISION       = CASE WHEN v.ID_CATEGORIA = p.ID_CATEGORIA THEN v.REVISION ELSE p.REVISION END,
                                       PRECIO         = @LNPRECIO,
                                       RESIDUAL       = @LNRESIDU,
                                       DEPRECIABLE    = @LBDEPREC,
                                       VIDA_MESES     = @LIMESES,
                                       FECHA_USO      = @LDFECHAU,
                                       ID_USUARIO     = @LIUSUARI,
                                       FECHA_REGISTRO = SYSUTCDATETIME()
                                FROM   INV.ACTIVO_VALORACION AS v
                                       INNER JOIN
                                       INV.POLITICA_DEPRECIACION AS p
                                       ON p.ID_CATEGORIA = @LICATEGO
                                WHERE  v.ID_ACTIVO = @LIACTIVO;
                        END
                    ELSE
                        IF @LVACTU01 IS NOT NULL
                            THROW 51002, N'La valoración existente debe conservarse o corregirse, no borrarse.', 1;
                    SET @LXDESPUE = (SELECT a.*,
                                            i.MARCA,
                                            i.MODELO,
                                            i.ID_FAMILIA,
                                            (SELECT   s.ID_ESPECIFICACION AS id,
                                                      s.VALOR_TEXTO AS value
                                             FROM     INV.ACTIVO_ESPECIFICACION AS s
                                             WHERE    s.ID_ACTIVO = @LIACTIVO
                                             ORDER BY s.ID_ESPECIFICACION
                                             FOR      XML PATH ('item'), ROOT ('specifications'), TYPE),
                                            (SELECT v.*
                                             FROM   INV.ACTIVO_VALORACION AS v
                                             WHERE  v.ID_ACTIVO = @LIACTIVO
                                             FOR    XML PATH ('valuation'), BINARY BASE64, TYPE)
                                     FROM   INV.ACTIVO AS a
                                            INNER JOIN
                                            INV.ITEM AS i
                                            ON i.ID_ITEM = a.ID_ITEM
                                     WHERE  a.ID_ACTIVO = @LIACTIVO
                                     FOR    XML PATH ('asset'), BINARY BASE64, TYPE);
                    INSERT  INV.ACTIVO_EDICION (CLAVE, ID_ACTIVO, ID_USUARIO, MOTIVO, ANTES, DESPUES, SOLICITUD)
                    VALUES                    (@LGCLAVE, @LIACTIVO, @LIUSUARI, @LSMOTIVO, @LXANTES, @LXDESPUE, @LXDATOSX);
                    INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO, DETALLE)
                    VALUES            (@LIUSUARI, 30, 2, @LIACTIVO, LEFT(N'Ficha actualizada: ' + @LSMOTIVO, 500));
                    COMMIT TRANSACTION;
                END TRY
                BEGIN CATCH
                    IF @@TRANCOUNT > 0
                        ROLLBACK;
                    THROW;
                END CATCH
                RETURN;
            END
        -- 3: ACTIVO ELIMINAR
        IF @LITIPSQL = 3
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                IF SEC.fnEsAdministrador(@LIUSUARI) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 304) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                    THROW 51003, N'Solo un administrador puede eliminar registros de activos.', 1;
                BEGIN TRANSACTION;
                BEGIN TRY
                    DECLARE @LIESTA02 AS INT, @LIUBIC02 AS INT, @LSMOTI01 AS NVARCHAR (1000);
                    SELECT @LIESTA02 = ESTADO_REGISTRO,
                           @LIUBIC02 = ID_UBICACION_ACTUAL
                    FROM   INV.ACTIVO WITH (UPDLOCK, HOLDLOCK)
                    WHERE  ID_ACTIVO = @LIACTIVO;
                    IF @LIESTA02 IS NULL
                        THROW 51004, N'Activo inexistente.', 1;
                    IF SEC.fnPuedeActivo(@LIUSUARI, @LIACTIVO) = 0
                        THROW 51003, N'Activo fuera de alcance.', 1;
                    IF @LIESTA02 = 2
                        THROW 51009, N'Este registro ya fue eliminado.', 1;
                    SET @LSMOTI01 = INV.fnBloqueoAnulacionActivo(@LIACTIVO);
                    IF @LSMOTI01 IS NOT NULL
                        THROW 51009, @LSMOTI01, 1;
                    UPDATE INV.ACTIVO
                    SET    ESTADO_REGISTRO = 2
                    WHERE  ID_ACTIVO = @LIACTIVO;
                    INSERT  INV.KARDEX_MOVIMIENTO (ID_ACTIVO, ID_TIPO_MOVIMIENTO, ID_UBICACION_ORIGEN, ORIGEN_HISTORICO, ID_USUARIO_EJECUTA, ID_ESTADO_EVENTO, OBSERVACIONES)
                    VALUES                       (@LIACTIVO, 9, @LIUBIC02, INV.fnRutaUbicacion(@LIUBIC02), @LIUSUARI, 2, N'Anulación de registro de activo');
                    INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO, DETALLE)
                    VALUES            (@LIUSUARI, 30, 304, @LIACTIVO, N'Anulación de registro de activo');
                    COMMIT TRANSACTION;
                END TRY
                BEGIN CATCH
                    IF @@TRANCOUNT > 0
                        ROLLBACK;
                    THROW;
                END CATCH
                RETURN;
            END
        -- 4: ACTIVO CAMBIAR NOMBRE
        IF @LITIPSQL = 4
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 302) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                    THROW 51003, N'No tiene permiso para editar activos.', 1;
                SET @LSNOMBRE = LTRIM(RTRIM(@LSNOMBRE));
                IF NULLIF (@LSNOMBRE, N'') IS NULL
                    THROW 51002, N'Escriba el nombre del producto.', 1;
                BEGIN TRY
                    BEGIN TRANSACTION;
                    DECLARE @LSACTUAL AS NVARCHAR (200);
                    SELECT @LSACTUAL = COALESCE (a.NOMBRE_PRODUCTO, i.DESCRIPCION)
                    FROM   INV.ACTIVO AS a WITH (UPDLOCK, HOLDLOCK)
                           INNER JOIN
                           INV.ITEM AS i
                           ON i.ID_ITEM = a.ID_ITEM
                    WHERE  a.ID_ACTIVO = @LIACTIVO
                           AND a.ESTADO_REGISTRO <> 2
                           AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1;
                    IF @LSACTUAL IS NULL
                        THROW 51003, N'Activo inexistente o fuera de su alcance.', 1;
                    IF @LSACTUAL COLLATE Latin1_General_100_BIN2 <> @LSANTERI COLLATE Latin1_General_100_BIN2
                        THROW 51009, N'El nombre cambió en otra sesión. Actualice el inventario antes de editar.', 1;
                    IF @LSACTUAL COLLATE Latin1_General_100_BIN2 <> @LSNOMBRE COLLATE Latin1_General_100_BIN2
                        BEGIN
                            UPDATE INV.ACTIVO
                            SET    NOMBRE_PRODUCTO = @LSNOMBRE
                            WHERE  ID_ACTIVO = @LIACTIVO;
                            INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO, DETALLE)
                            VALUES            (@LIUSUARI, 30, 2, @LIACTIVO, LEFT(N'Nombre: ' + @LSACTUAL + N' -> ' + @LSNOMBRE, 500));
                        END
                    SELECT ID_ACTIVO AS id,
                           CODIGO_PATRIMONIAL AS code,
                           TOKEN_QR AS token,
                           @LSNOMBRE AS name
                    FROM   INV.ACTIVO
                    WHERE  ID_ACTIVO = @LIACTIVO;
                    COMMIT TRANSACTION;
                END TRY
                BEGIN CATCH
                    IF @@TRANCOUNT > 0
                        ROLLBACK;
                    THROW;
                END CATCH
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO

/*
 PROCEDIMIENTO : INV.SQL_MOVIMIENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE [INV].[SQL_MOVIMIENTO]
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LGCLAVE         UNIQUEIDENTIFIER=NULL,
    @LSHUELLA        CHAR (64)=NULL,
    @LIMOVIMI        BIGINT=NULL,
    @LXDATOSX        XML=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    -- 3: SOLICITAR MOVIMIENTO; 4: AUTORIZAR MOVIMIENTO; 5: DESPACHAR MOVIMIENTO; 6: RECIBIR MOVIMIENTO
    IF @LITIPSQL IN (3, 4, 5, 6)
        BEGIN
            DECLARE @LIACCION AS INT = CASE @LITIPSQL WHEN 3 THEN 402 WHEN 4 THEN 403 WHEN 5 THEN 404 WHEN 6 THEN 405 END;
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            SET NOCOUNT ON;
            SET XACT_ABORT ON;
            IF @LXDATOSX IS NULL
               OR @LXDATOSX.value('count(/request)', 'int') <> 1
                THROW 51002, N'Payload inválido.', 1;
            DECLARE @LIPERMIS_REG AS INT = CASE WHEN @LIACCION = 202 THEN 302 WHEN @LIACCION = 703 THEN 1302 WHEN @LIACCION = 704 THEN 1402 WHEN @LIACCION IN (1103, 1104) THEN 1102 ELSE @LIACCION END;
            IF SEC.fnTienePermiso(@LIUSUARI, @LIPERMIS_REG) = 0
                THROW 51003, N'Permiso insuficiente.', 1;
            DECLARE @LIIDREGI_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/id/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIACTIVO_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/assetId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIUBICAC_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LSNOMBRE_REG AS NVARCHAR (200) = NULLIF (@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(4000)'), N''), @LINUEVO_REG AS BIGINT, @LITIPS01_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/typeId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LITERCER_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
            IF @LIIDREGI_REG IS NOT NULL
               AND @LIACCION IN (202, 502, 703)
               AND SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                THROW 51003, N'Editar registros está reservado al Administrador.', 1;
            BEGIN TRY
                BEGIN TRANSACTION;
                IF @LIACCION IN (402)
                    BEGIN
                        IF @LITIPS01_REG = 9
                            THROW 51002, N'Tipo de movimiento no permitido.', 1;
                        IF @LITIPS01_REG = 8
                            THROW 51003, N'Use la anulación administrativa del ingreso.', 1;
                        IF SEC.fnPuedeActivo(@LIUSUARI, @LIACTIVO_REG) = 0
                            THROW 51003, N'Activo fuera de su alcance.', 1;
                        DECLARE @LIMODO_REG AS INT, @LBREQUIE_REG AS BIT, @LIORIGEN_REG AS INT, @LIESTA01_REG AS INT, @LGTOKENQ_REG AS UNIQUEIDENTIFIER = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/idempotencyKey/text())[1]', 'nvarchar(4000)'), N'') AS UNIQUEIDENTIFIER);
                        SELECT @LIMODO_REG = MODO,
                               @LBREQUIE_REG = REQUIERE_TERCERO
                        FROM   INV.TIPO_MOVIMIENTO
                        WHERE  ID_TIPO_MOVIMIENTO = @LITIPS01_REG;
                        SELECT @LIORIGEN_REG = ID_UBICACION_ACTUAL,
                               @LIESTA01_REG = ESTADO_REGISTRO
                        FROM   INV.ACTIVO WITH (UPDLOCK, HOLDLOCK)
                        WHERE  ID_ACTIVO = @LIACTIVO_REG;
                        IF @LIESTA01_REG NOT IN (10, 11)
                           OR @LIMODO_REG IS NULL
                           OR @LIMODO_REG = 1
                            THROW 51002, N'El activo o tipo de movimiento no admite esta operación.', 1;
                        IF @LIMODO_REG = 2
                           AND (@LIUBICAC_REG IS NULL
                                OR @LIUBICAC_REG = @LIORIGEN_REG)
                            THROW 51002, N'Seleccione un destino diferente al origen.', 1;
                        IF @LIMODO_REG = 2
                           AND NOT EXISTS (SELECT 1
                                           FROM   SEC.fnUbicaciones(@LIUSUARI)
                                           WHERE  ID_UBICACION = @LIUBICAC_REG)
                            THROW 51003, N'Destino fuera de su alcance.', 1;
                        IF @LIMODO_REG = 3
                           AND @LIUBICAC_REG IS NOT NULL
                            THROW 51002, N'Una salida externa no tiene destino interno.', 1;
                        IF @LBREQUIE_REG = 1
                           AND @LITERCER_REG IS NULL
                            THROW 51002, N'Indique la institución destinataria.', 1;
                        IF @LGTOKENQ_REG IS NULL
                            THROW 51002, N'Clave de idempotencia requerida.', 1;
                        IF EXISTS (SELECT 1
                                   FROM   INV.MOVIMIENTO
                                   WHERE  CLAVE_IDEMPOTENCIA = @LGTOKENQ_REG)
                            BEGIN
                                IF NOT EXISTS (SELECT 1
                                               FROM   INV.MOVIMIENTO
                                               WHERE  CLAVE_IDEMPOTENCIA = @LGTOKENQ_REG
                                                      AND ID_USUARIO_SOLICITA = @LIUSUARI
                                                      AND ID_ACTIVO = @LIACTIVO_REG
                                                      AND ID_TIPO_MOVIMIENTO = @LITIPS01_REG
                                                      AND ISNULL(ID_UBICACION_DESTINO, 0) = ISNULL(@LIUBICAC_REG, 0)
                                                      AND ISNULL(ID_TERCERO, 0) = ISNULL(@LITERCER_REG, 0)
                                                      AND MOTIVO = NULLIF (@LXDATOSX.value('(/request/reason/text())[1]', 'nvarchar(4000)'), N''))
                                    THROW 51009, N'Clave de idempotencia usada para otra solicitud.', 1;
                                SELECT @LINUEVO_REG = ID_MOVIMIENTO
                                FROM   INV.MOVIMIENTO
                                WHERE  CLAVE_IDEMPOTENCIA = @LGTOKENQ_REG;
                            END
                        ELSE
                            BEGIN
                                IF @LITERCER_REG IS NOT NULL
                                   AND NOT EXISTS (SELECT 1
                                                   FROM   INV.TERCERO WITH (HOLDLOCK)
                                                   WHERE  ID_TERCERO = @LITERCER_REG
                                                          AND ESTADO_REGISTRO = 1)
                                    THROW 51002, N'La institución está inactiva o eliminada. Seleccione otra.', 1;
                                INSERT  INV.MOVIMIENTO (ID_ACTIVO, ID_TIPO_MOVIMIENTO, ID_UBICACION_ORIGEN, ID_UBICACION_DESTINO, ID_TERCERO, ID_USUARIO_SOLICITA, MOTIVO, CLAVE_IDEMPOTENCIA)
                                VALUES                (@LIACTIVO_REG, @LITIPS01_REG, @LIORIGEN_REG, @LIUBICAC_REG, @LITERCER_REG, @LIUSUARI, NULLIF (@LXDATOSX.value('(/request/reason/text())[1]', 'nvarchar(4000)'), N''), @LGTOKENQ_REG);
                                SET @LINUEVO_REG = SCOPE_IDENTITY();
                                INSERT INV.KARDEX_MOVIMIENTO (ID_ACTIVO, ID_MOVIMIENTO, ID_TIPO_MOVIMIENTO, ID_UBICACION_ORIGEN, ID_UBICACION_DESTINO, ORIGEN_HISTORICO, DESTINO_HISTORICO, ID_USUARIO_EJECUTA, ID_ESTADO_EVENTO, OBSERVACIONES)
                                SELECT @LIACTIVO_REG,
                                       @LINUEVO_REG,
                                       @LITIPS01_REG,
                                       @LIORIGEN_REG,
                                       @LIUBICAC_REG,
                                       INV.fnRutaUbicacion(@LIORIGEN_REG),
                                       COALESCE (INV.fnRutaUbicacion(@LIUBICAC_REG), (SELECT NOMBRE
                                                                                      FROM   INV.TERCERO
                                                                                      WHERE  ID_TERCERO = @LITERCER_REG)),
                                       @LIUSUARI,
                                       201,
                                       NULLIF (@LXDATOSX.value('(/request/reason/text())[1]', 'nvarchar(4000)'), N'');
                            END
                    END
                ELSE
                    IF @LIACCION IN (403, 404, 405)
                        BEGIN
                            DECLARE @LIMOV_REG AS BIGINT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/movementId/text())[1]', 'nvarchar(4000)'), N'') AS BIGINT), @LIESTA02_REG AS INT, @LIDESTIN_REG AS INT, @LIMOVORI_REG AS INT, @LIAUTORI_REG AS INT, @LIMOVTIP_REG AS INT, @LINUEVOE_REG AS INT;
                            SELECT @LIACTIVO_REG = ID_ACTIVO,
                                   @LIESTA02_REG = ESTADO_REGISTRO,
                                   @LIDESTIN_REG = ID_UBICACION_DESTINO,
                                   @LIMOVORI_REG = ID_UBICACION_ORIGEN,
                                   @LIAUTORI_REG = ID_USUARIO_AUTORIZA,
                                   @LIMOVTIP_REG = ID_TIPO_MOVIMIENTO
                            FROM   INV.MOVIMIENTO WITH (UPDLOCK, HOLDLOCK)
                            WHERE  ID_MOVIMIENTO = @LIMOV_REG;
                            IF @LIACTIVO_REG IS NULL
                                THROW 51004, N'Movimiento inexistente.', 1;
                            IF SEC.fnPuedeActivo(@LIUSUARI, @LIACTIVO_REG) = 0
                                THROW 51003, N'Activo fuera de su alcance.', 1;
                            IF @LIDESTIN_REG IS NOT NULL
                               AND NOT EXISTS (SELECT 1
                                               FROM   SEC.fnUbicaciones(@LIUSUARI)
                                               WHERE  ID_UBICACION = @LIDESTIN_REG)
                                THROW 51003, N'Destino fuera de su alcance.', 1;
                            IF @LIMOVTIP_REG IN (4, 7)
                               AND SEC.fnEsAdministrador(@LIUSUARI) = 0
                                THROW 51003, N'Solo un administrador puede autorizar y confirmar salidas definitivas.', 1;
                            IF (@LIACCION = 403
                                AND @LIESTA02_REG <> 201)
                               OR (@LIACCION = 404
                                   AND @LIESTA02_REG <> 204)
                               OR (@LIACCION = 405
                                   AND @LIESTA02_REG <> 202)
                                THROW 51009, N'El movimiento cambió de estado. Recargue la lista.', 1;
                            SET @LINUEVOE_REG = CASE @LIACCION WHEN 403 THEN 204 WHEN 404 THEN 202 ELSE 203 END;
                            UPDATE INV.MOVIMIENTO
                            SET    ESTADO_REGISTRO     = @LINUEVOE_REG,
                                   ID_USUARIO_AUTORIZA = CASE WHEN @LIACCION = 403 THEN @LIUSUARI ELSE ID_USUARIO_AUTORIZA END,
                                   ID_USUARIO_EJECUTA  = CASE WHEN @LIACCION = 404 THEN @LIUSUARI ELSE ID_USUARIO_EJECUTA END,
                                   ID_USUARIO_RECIBE   = CASE WHEN @LIACCION = 405 THEN @LIUSUARI ELSE ID_USUARIO_RECIBE END
                            WHERE  ID_MOVIMIENTO = @LIMOV_REG;
                            IF @LIACCION = 405
                                UPDATE INV.ACTIVO
                                SET    ID_UBICACION_ACTUAL = @LIDESTIN_REG,
                                       ESTADO_REGISTRO     = COALESCE (t.ESTADO_DESTINO, a.ESTADO_REGISTRO)
                                FROM   INV.ACTIVO AS a
                                       INNER JOIN
                                       INV.TIPO_MOVIMIENTO AS t
                                       ON t.ID_TIPO_MOVIMIENTO = @LIMOVTIP_REG
                                WHERE  a.ID_ACTIVO = @LIACTIVO_REG;
                            INSERT INV.KARDEX_MOVIMIENTO (ID_ACTIVO, ID_MOVIMIENTO, ID_TIPO_MOVIMIENTO, ID_UBICACION_ORIGEN, ID_UBICACION_DESTINO, ORIGEN_HISTORICO, DESTINO_HISTORICO, ID_USUARIO_AUTORIZA, ID_USUARIO_EJECUTA, ID_ESTADO_EVENTO)
                            SELECT @LIACTIVO_REG,
                                   @LIMOV_REG,
                                   @LIMOVTIP_REG,
                                   @LIMOVORI_REG,
                                   @LIDESTIN_REG,
                                   INV.fnRutaUbicacion(@LIMOVORI_REG),
                                   COALESCE (INV.fnRutaUbicacion(@LIDESTIN_REG), (SELECT t.NOMBRE
                                                                                  FROM   INV.TERCERO AS t
                                                                                         INNER JOIN
                                                                                         INV.MOVIMIENTO AS m
                                                                                         ON m.ID_TERCERO = t.ID_TERCERO
                                                                                  WHERE  m.ID_MOVIMIENTO = @LIMOV_REG)),
                                   CASE WHEN @LIACCION = 403 THEN @LIUSUARI ELSE @LIAUTORI_REG END,
                                   @LIUSUARI,
                                   @LINUEVOE_REG;
                            IF @LIACCION = 405
                               AND @LIMOVTIP_REG IN (4, 7)
                                EXECUTE INV.sp_EgresoRegistrar @LIUSUARI, @LIMOV_REG;
                            SET @LINUEVO_REG = @LIMOV_REG;
                        END
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                VALUES            (@LIUSUARI, @LIPERMIS_REG / 10, @LIACCION, @LINUEVO_REG);
                COMMIT TRANSACTION;
                SET @LINUMRES = @LINUEVO_REG;
                IF @LBDEVOLV = 1
                    SELECT @LINUEVO_REG AS id;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0
                    ROLLBACK;
                THROW;
            END CATCH
            RETURN;
        END
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- 1: LOTE MOVIMIENTO RESERVAR
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 402) = 0
                    THROW 51003, N'No tiene permiso para movimientos.', 1;
                DECLARE @LGPROBE AS UNIQUEIDENTIFIER;
                SELECT @LGPROBE = CLAVE
                FROM   INV.LOTE_MOVIMIENTO
                WHERE  CLAVE = @LGCLAVE;
                IF @@TRANCOUNT = 0
                    THROW 51002, N'El lote requiere una transacción activa.', 1;
                DECLARE @LILOCK AS INT, @LSRESOUR AS NVARCHAR (255) = N'GUI_LOTE_MOVIMIENTO_' + CONVERT (NVARCHAR (36), @LGCLAVE);
                EXECUTE @LILOCK = sys.sp_getapplock @Resource = @LSRESOUR, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
                IF @LILOCK < 0
                    THROW 51009, N'El lote se está procesando. Reintente con la misma solicitud.', 1;
                IF EXISTS (SELECT 1
                           FROM   INV.LOTE_MOVIMIENTO
                           WHERE  CLAVE = @LGCLAVE)
                    BEGIN
                        IF NOT EXISTS (SELECT 1
                                       FROM   INV.LOTE_MOVIMIENTO
                                       WHERE  CLAVE = @LGCLAVE
                                              AND ID_USUARIO = @LIUSUARI
                                              AND HUELLA = @LSHUELLA)
                            THROW 51009, N'La clave del lote corresponde a otros datos.', 1;
                    END
                ELSE
                    INSERT  INV.LOTE_MOVIMIENTO (CLAVE, ID_USUARIO, HUELLA)
                    VALUES                     (@LGCLAVE, @LIUSUARI, @LSHUELLA);
                RETURN;
            END
        -- 2: MOVIMIENTO VINCULAR LOTE
        IF @LITIPSQL = 2
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 402) = 0
                    THROW 51003, N'Permiso insuficiente.', 1;
                IF NOT EXISTS (SELECT 1
                               FROM   INV.LOTE_MOVIMIENTO
                               WHERE  CLAVE = @LGCLAVE
                                      AND ID_USUARIO = @LIUSUARI)
                    THROW 51003, N'Lote fuera de alcance.', 1;
                IF NOT EXISTS (SELECT 1
                               FROM   INV.MOVIMIENTO WITH (UPDLOCK, HOLDLOCK)
                               WHERE  ID_MOVIMIENTO = @LIMOVIMI
                                      AND ID_USUARIO_SOLICITA = @LIUSUARI
                                      AND SEC.fnPuedeActivo(@LIUSUARI, ID_ACTIVO) = 1
                                      AND (CLAVE_LOTE IS NULL
                                           OR CLAVE_LOTE = @LGCLAVE))
                    THROW 51003, N'Movimiento fuera de alcance o de otro lote.', 1;
                UPDATE INV.MOVIMIENTO
                SET    CLAVE_LOTE = @LGCLAVE
                WHERE  ID_MOVIMIENTO = @LIMOVIMI
                       AND CLAVE_LOTE IS NULL;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
IF OBJECT_ID(N'INV.SQL_UBICACION',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_UBICACION AS RETURN;');
GO

/*
 PROCEDIMIENTO : INV.SQL_UBICACION
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.SQL_UBICACION
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LXDATOSX        XML=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 3)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: GUARDAR UBICACIÓN; 3: ELIMINAR UBICACIÓN
    IF @LITIPSQL IN (1, 3)
        BEGIN
            DECLARE @LIACCION AS INT = CASE @LITIPSQL WHEN 1 THEN 502 WHEN 3 THEN 503 END;
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            SET NOCOUNT ON;
            SET XACT_ABORT ON;
            IF @LXDATOSX IS NULL
               OR @LXDATOSX.value('count(/request)', 'int') <> 1
                THROW 51002, N'Payload inválido.', 1;
            DECLARE @LIPERMIS_REG AS INT = CASE WHEN @LIACCION = 202 THEN 302 WHEN @LIACCION = 703 THEN 1302 WHEN @LIACCION = 704 THEN 1402 WHEN @LIACCION IN (1103, 1104) THEN 1102 ELSE @LIACCION END;
            IF SEC.fnTienePermiso(@LIUSUARI, @LIPERMIS_REG) = 0
                THROW 51003, N'Permiso insuficiente.', 1;
            DECLARE @LIIDREGI_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/id/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIACTIVO_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/assetId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIUBICAC_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LSNOMBRE_REG AS NVARCHAR (200) = NULLIF (@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(4000)'), N''), @LINUEVO_REG AS BIGINT, @LITIPS01_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/typeId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LITERCER_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
            IF @LIIDREGI_REG IS NOT NULL
               AND @LIACCION IN (202, 502, 703)
               AND SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                THROW 51003, N'Editar registros está reservado al Administrador.', 1;
            BEGIN TRY
                BEGIN TRANSACTION;
                IF @LIACCION IN (503)
                    BEGIN
                        DECLARE @LIUBICDE_REG AS INT;
                        EXECUTE @LIUBICDE_REG = sys.sp_getapplock @Resource = 'GUI_UBICACIONES', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
                        IF @LIUBICDE_REG < 0
                            THROW 51009, N'La estructura está siendo modificada. Reintente.', 1;
                        IF NOT EXISTS (SELECT 1
                                       FROM   SEC.fnUbicaciones(@LIUSUARI)
                                       WHERE  ID_UBICACION = @LIIDREGI_REG)
                            THROW 51003, N'Ubicación inexistente o fuera de su alcance.', 1;
                        IF NOT EXISTS (SELECT 1
                                       FROM   INV.UBICACION WITH (UPDLOCK, HOLDLOCK)
                                       WHERE  ID_UBICACION = @LIIDREGI_REG
                                              AND ESTADO_REGISTRO <> 2)
                            THROW 51004, N'La ubicación ya fue eliminada o no existe.', 1;
                        IF EXISTS (SELECT 1
                                   FROM   INV.UBICACION
                                   WHERE  ID_UBICACION_PADRE = @LIIDREGI_REG
                                          AND ESTADO_REGISTRO <> 2)
                            THROW 51009, N'La ubicación contiene otros espacios. Gestione primero las ubicaciones hijas.', 1;
                        IF EXISTS (SELECT 1
                                   FROM   INV.ACTIVO
                                   WHERE  ID_UBICACION_ACTUAL = @LIIDREGI_REG)
                            THROW 51009, N'La ubicación tiene activos asignados. Trasládelos primero.', 1;
                        IF EXISTS (SELECT 1
                                   FROM   INV.MOVIMIENTO
                                   WHERE  (ID_UBICACION_ORIGEN = @LIIDREGI_REG
                                           OR ID_UBICACION_DESTINO = @LIIDREGI_REG)
                                          AND ESTADO_REGISTRO IN (201, 202, 204))
                            THROW 51009, N'La ubicación participa en movimientos pendientes.', 1;
                        IF EXISTS (SELECT 1
                                   FROM   SEC.USUARIO_ALCANCE
                                   WHERE  ID_UBICACION = @LIIDREGI_REG)
                            THROW 51009, N'La ubicación está asignada como alcance de usuarios. Modifique esas asignaciones primero.', 1;
                        UPDATE INV.UBICACION
                        SET    ESTADO_REGISTRO = 2
                        WHERE  ID_UBICACION = @LIIDREGI_REG;
                        SET @LINUEVO_REG = @LIIDREGI_REG;
                    END
                ELSE
                    IF @LIACCION IN (502)
                        BEGIN
                            DECLARE @LIPADRE_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/parentId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
                            IF @LIPADRE_REG IS NOT NULL
                               AND NOT EXISTS (SELECT 1
                                               FROM   SEC.fnUbicaciones(@LIUSUARI)
                                               WHERE  ID_UBICACION = @LIPADRE_REG)
                                THROW 51003, N'Ubicación padre fuera de su alcance.', 1;
                            IF @LIPADRE_REG IS NULL
                               AND NOT EXISTS (SELECT 1
                                               FROM   SEC.USUARIO_ALCANCE
                                               WHERE  ID_USUARIO = @LIUSUARI
                                                      AND ID_UBICACION IS NULL)
                                THROW 51003, N'Solo alcance global puede crear raíces.', 1;
                            IF NOT EXISTS (SELECT 1
                                           FROM   SYST.PARAMETRO_VALOR
                                           WHERE  ID_PARAMETRO_VALOR = @LITIPS01_REG
                                                  AND ID_PARAMETRO_TIPO = 2)
                                THROW 51002, N'Tipo de espacio inválido.', 1;
                            IF @LIIDREGI_REG IS NOT NULL
                                BEGIN
                                    IF NOT EXISTS (SELECT 1
                                                   FROM   SEC.USUARIO_ALCANCE
                                                   WHERE  ID_USUARIO = @LIUSUARI
                                                          AND ID_UBICACION IS NULL)
                                        THROW 51003, N'Reestructurar requiere alcance global.', 1;
                                    DECLARE @LILOCK_REG AS INT;
                                    EXECUTE @LILOCK_REG = sys.sp_getapplock @Resource = 'GUI_UBICACIONES', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
                                    IF @LILOCK_REG < 0
                                        THROW 51009, N'La estructura está siendo modificada.', 1;
                                    DECLARE @LBCICLO_REG AS BIT = 0;
                                    WITH   hijos
                                    AS     (SELECT ID_UBICACION
                                            FROM   INV.UBICACION
                                            WHERE  ID_UBICACION = @LIIDREGI_REG
                                            UNION ALL
                                            SELECT u.ID_UBICACION
                                            FROM   INV.UBICACION AS u
                                                   INNER JOIN
                                                   hijos AS h
                                                   ON u.ID_UBICACION_PADRE = h.ID_UBICACION)
                                    SELECT @LBCICLO_REG = 1
                                    FROM   hijos
                                    WHERE  ID_UBICACION = @LIPADRE_REG
                                    OPTION (MAXRECURSION 100);
                                    IF @LBCICLO_REG = 1
                                        THROW 51002, N'La ubicación produciría un ciclo.', 1;
                                    UPDATE INV.UBICACION
                                    SET    NOMBRE                = @LSNOMBRE_REG,
                                           ID_TIPO_ESPACIO_PARAM = @LITIPS01_REG,
                                           ID_UBICACION_PADRE    = @LIPADRE_REG,
                                           ID_RESPONSABLE        = NULLIF (@LXDATOSX.value('(/request/responsibleId/text())[1]', 'nvarchar(4000)'), N'')
                                    WHERE  ID_UBICACION = @LIIDREGI_REG;
                                    IF @@ROWCOUNT = 0
                                        THROW 51004, N'Ubicación inexistente.', 1;
                                    SET @LINUEVO_REG = @LIIDREGI_REG;
                                END
                            ELSE
                                BEGIN
                                    DECLARE @LIUBICAU_REG AS INT;
                                    EXECUTE @LIUBICAU_REG = sys.sp_getapplock @Resource = 'GUI_UBICACIONES', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
                                    IF @LIUBICAU_REG < 0
                                        THROW 51009, N'La estructura está siendo modificada. Reintente.', 1;
                                    IF EXISTS (SELECT 1
                                               FROM   INV.UBICACION
                                               WHERE  ISNULL(ID_UBICACION_PADRE, 0) = ISNULL(@LIPADRE_REG, 0)
                                                      AND LTRIM(RTRIM(NOMBRE)) = LTRIM(RTRIM(@LSNOMBRE_REG))
                                                      AND ESTADO_REGISTRO <> 2)
                                        THROW 51009, N'Ya existe un espacio con ese nombre en la ubicación elegida.', 1;
                                    DECLARE @LSUBICAU_REG AS VARCHAR (50), @LIUBIC01_REG AS BIGINT, @LIUBIC02_REG AS INT;
                                    SET @LIUBIC02_REG = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/responsibleId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
                                    IF @LIUBIC02_REG IS NULL
                                       AND @LIPADRE_REG IS NOT NULL
                                        SELECT @LIUBIC02_REG = ID_RESPONSABLE
                                        FROM   INV.UBICACION
                                        WHERE  ID_UBICACION = @LIPADRE_REG;
                                    WHILE 1 = 1
                                        BEGIN
                                            SELECT @LIUBIC01_REG =  NEXT VALUE FOR INV.SEQ_CODIGO_UBICACION;
                                            SET @LSUBICAU_REG = 'UBI-' + REPLICATE('0', CASE WHEN LEN(CONVERT (VARCHAR (20), @LIUBIC01_REG)) < 6 THEN 6 - LEN(CONVERT (VARCHAR (20), @LIUBIC01_REG)) ELSE 0 END) + CONVERT (VARCHAR (20), @LIUBIC01_REG);
                                            IF NOT EXISTS (SELECT 1
                                                           FROM   INV.UBICACION
                                                           WHERE  CODIGO = @LSUBICAU_REG)
                                                BREAK;
                                        END
                                    INSERT  INV.UBICACION (CODIGO, NOMBRE, ID_TIPO_ESPACIO_PARAM, ID_UBICACION_PADRE, ID_RESPONSABLE)
                                    VALUES               (@LSUBICAU_REG, @LSNOMBRE_REG, @LITIPS01_REG, @LIPADRE_REG, @LIUBIC02_REG);
                                    SET @LINUEVO_REG = SCOPE_IDENTITY();
                                END
                        END
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                VALUES            (@LIUSUARI, @LIPERMIS_REG / 10, @LIACCION, @LINUEVO_REG);
                COMMIT TRANSACTION;
                SET @LINUMRES = @LINUEVO_REG;
                IF @LBDEVOLV = 1
                    SELECT @LINUEVO_REG AS id;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0
                    ROLLBACK;
                THROW;
            END CATCH
            RETURN;
        END
END
GO
IF OBJECT_ID(N'INV.SQL_MANTENIMIENTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_MANTENIMIENTO AS RETURN;');
GO

/*
 PROCEDIMIENTO : INV.SQL_MANTENIMIENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.SQL_MANTENIMIENTO
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LXDATOSX        XML=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: REGISTRAR MANTENIMIENTO
    IF @LITIPSQL IN (1)
        BEGIN
            DECLARE @LIACCION AS INT = CASE @LITIPSQL WHEN 1 THEN 602 END;
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            SET NOCOUNT ON;
            SET XACT_ABORT ON;
            IF @LXDATOSX IS NULL
               OR @LXDATOSX.value('count(/request)', 'int') <> 1
                THROW 51002, N'Payload inválido.', 1;
            DECLARE @LIPERMIS_REG AS INT = CASE WHEN @LIACCION = 202 THEN 302 WHEN @LIACCION = 703 THEN 1302 WHEN @LIACCION = 704 THEN 1402 WHEN @LIACCION IN (1103, 1104) THEN 1102 ELSE @LIACCION END;
            IF SEC.fnTienePermiso(@LIUSUARI, @LIPERMIS_REG) = 0
                THROW 51003, N'Permiso insuficiente.', 1;
            DECLARE @LIIDREGI_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/id/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIACTIVO_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/assetId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIUBICAC_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LSNOMBRE_REG AS NVARCHAR (200) = NULLIF (@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(4000)'), N''), @LINUEVO_REG AS BIGINT, @LITIPS01_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/typeId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LITERCER_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
            IF @LIIDREGI_REG IS NOT NULL
               AND @LIACCION IN (202, 502, 703)
               AND SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                THROW 51003, N'Editar registros está reservado al Administrador.', 1;
            BEGIN TRY
                BEGIN TRANSACTION;
                IF @LIACCION IN (602)
                    BEGIN
                        IF SEC.fnPuedeActivo(@LIUSUARI, @LIACTIVO_REG) = 0
                            THROW 51003, N'Activo fuera de su alcance.', 1;
                        IF NOT EXISTS (SELECT 1
                                       FROM   INV.ACTIVO WITH (UPDLOCK, HOLDLOCK)
                                       WHERE  ID_ACTIVO = @LIACTIVO_REG
                                              AND ESTADO_REGISTRO <> 2)
                            THROW 51009, N'El activo fue eliminado; no admite nuevos mantenimientos.', 1;
                        INSERT  INV.MANTENIMIENTO (ID_ACTIVO, FECHA_PROGRAMADA, DESCRIPCION, ID_TECNICO)
                        VALUES                   (@LIACTIVO_REG, NULLIF (@LXDATOSX.value('(/request/date/text())[1]', 'nvarchar(4000)'), N''), NULLIF (@LXDATOSX.value('(/request/description/text())[1]', 'nvarchar(4000)'), N''), NULLIF (@LXDATOSX.value('(/request/technicianId/text())[1]', 'nvarchar(4000)'), N''));
                        SET @LINUEVO_REG = SCOPE_IDENTITY();
                    END
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                VALUES            (@LIUSUARI, @LIPERMIS_REG / 10, @LIACCION, @LINUEVO_REG);
                COMMIT TRANSACTION;
                SET @LINUMRES = @LINUEVO_REG;
                IF @LBDEVOLV = 1
                    SELECT @LINUEVO_REG AS id;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0
                    ROLLBACK;
                THROW;
            END CATCH
            RETURN;
        END
END
GO
IF OBJECT_ID(N'DOC.SQL_DOCUMENTO',N'P') IS NULL EXEC(N'CREATE PROCEDURE DOC.SQL_DOCUMENTO AS RETURN;');
GO

/*
 PROCEDIMIENTO : DOC.SQL_DOCUMENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE DOC.SQL_DOCUMENTO
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LXDATOSX        XML=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: REGISTRAR DOCUMENTO
    IF @LITIPSQL IN (1)
        BEGIN
            DECLARE @LIACCION AS INT = CASE @LITIPSQL WHEN 1 THEN 702 END;
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            SET NOCOUNT ON;
            SET XACT_ABORT ON;
            IF @LXDATOSX IS NULL
               OR @LXDATOSX.value('count(/request)', 'int') <> 1
                THROW 51002, N'Payload inválido.', 1;
            DECLARE @LIPERMIS_REG AS INT = CASE WHEN @LIACCION = 202 THEN 302 WHEN @LIACCION = 703 THEN 1302 WHEN @LIACCION = 704 THEN 1402 WHEN @LIACCION IN (1103, 1104) THEN 1102 ELSE @LIACCION END;
            IF SEC.fnTienePermiso(@LIUSUARI, @LIPERMIS_REG) = 0
                THROW 51003, N'Permiso insuficiente.', 1;
            DECLARE @LIIDREGI_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/id/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIACTIVO_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/assetId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIUBICAC_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LSNOMBRE_REG AS NVARCHAR (200) = NULLIF (@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(4000)'), N''), @LINUEVO_REG AS BIGINT, @LITIPS01_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/typeId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LITERCER_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
            IF @LIIDREGI_REG IS NOT NULL
               AND @LIACCION IN (202, 502, 703)
               AND SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                THROW 51003, N'Editar registros está reservado al Administrador.', 1;
            BEGIN TRY
                BEGIN TRANSACTION;
                IF @LIACCION IN (702)
                    BEGIN
                        IF NOT EXISTS (SELECT 1
                                       FROM   INV.TERCERO WITH (HOLDLOCK)
                                       WHERE  ID_TERCERO = @LITERCER_REG
                                              AND ESTADO_REGISTRO = 1)
                            THROW 51002, N'El proveedor o institución no existe o está inactivo.', 1;
                        IF NOT EXISTS (SELECT 1
                                       FROM   SYST.PARAMETRO_VALOR
                                       WHERE  ID_PARAMETRO_VALOR = @LITIPS01_REG
                                              AND ID_PARAMETRO_TIPO = 3)
                            THROW 51002, N'Tipo de documento inválido.', 1;
                        INSERT  DOC.DOCUMENTO (ID_TIPO_DOCUMENTO, ID_TERCERO, NUMERO, FECHA, MONTO, ID_USUARIO)
                        VALUES               (@LITIPS01_REG, @LITERCER_REG, NULLIF (@LXDATOSX.value('(/request/number/text())[1]', 'nvarchar(4000)'), N''), NULLIF (@LXDATOSX.value('(/request/date/text())[1]', 'nvarchar(4000)'), N''), NULLIF (@LXDATOSX.value('(/request/amount/text())[1]', 'nvarchar(4000)'), N''), @LIUSUARI);
                        SET @LINUEVO_REG = SCOPE_IDENTITY();
                    END
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                VALUES            (@LIUSUARI, @LIPERMIS_REG / 10, @LIACCION, @LINUEVO_REG);
                COMMIT TRANSACTION;
                SET @LINUMRES = @LINUEVO_REG;
                IF @LBDEVOLV = 1
                    SELECT @LINUEVO_REG AS id;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0
                    ROLLBACK;
                THROW;
            END CATCH
            RETURN;
        END
END
GO
IF OBJECT_ID(N'INV.SQL_PROVEEDOR',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_PROVEEDOR AS RETURN;');
GO

/*
 PROCEDIMIENTO : INV.SQL_PROVEEDOR
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.SQL_PROVEEDOR
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LXDATOSX        XML=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 3)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: GUARDAR PROVEEDOR O INSTITUCIÓN; 3: DAR DE BAJA PROVEEDOR
    IF @LITIPSQL IN (1, 3)
        BEGIN
            DECLARE @LIACCION AS INT = CASE @LITIPSQL WHEN 1 THEN 703 WHEN 3 THEN 1303 END;
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            SET NOCOUNT ON;
            SET XACT_ABORT ON;
            IF @LXDATOSX IS NULL
               OR @LXDATOSX.value('count(/request)', 'int') <> 1
                THROW 51002, N'Payload inválido.', 1;
            DECLARE @LIPERMIS_REG AS INT = CASE WHEN @LIACCION = 202 THEN 302 WHEN @LIACCION = 703 THEN 1302 WHEN @LIACCION = 704 THEN 1402 WHEN @LIACCION IN (1103, 1104) THEN 1102 ELSE @LIACCION END;
            IF SEC.fnTienePermiso(@LIUSUARI, @LIPERMIS_REG) = 0
                THROW 51003, N'Permiso insuficiente.', 1;
            DECLARE @LIIDREGI_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/id/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIACTIVO_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/assetId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIUBICAC_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LSNOMBRE_REG AS NVARCHAR (200) = NULLIF (@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(4000)'), N''), @LINUEVO_REG AS BIGINT, @LITIPS01_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/typeId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LITERCER_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
            IF @LIIDREGI_REG IS NOT NULL
               AND @LIACCION IN (202, 502, 703)
               AND SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                THROW 51003, N'Editar registros está reservado al Administrador.', 1;
            BEGIN TRY
                BEGIN TRANSACTION;
                IF @LIACCION IN (1303)
                    BEGIN
                        IF SEC.fnEsAdministrador(@LIUSUARI) = 0
                            THROW 51003, N'Solo el Administrador puede eliminar proveedores.', 1;
                        IF NOT EXISTS (SELECT 1
                                       FROM   INV.TERCERO WITH (UPDLOCK, HOLDLOCK)
                                       WHERE  ID_TERCERO = @LIIDREGI_REG)
                            THROW 51004, N'Proveedor inexistente.', 1;
                        IF EXISTS (SELECT 1
                                   FROM   INV.TERCERO
                                   WHERE  ID_TERCERO = @LIIDREGI_REG
                                          AND ESTADO_REGISTRO = 2)
                            THROW 51009, N'El proveedor ya fue eliminado.', 1;
                        UPDATE INV.TERCERO
                        SET    ESTADO_REGISTRO = 2
                        WHERE  ID_TERCERO = @LIIDREGI_REG;
                        SET @LINUEVO_REG = @LIIDREGI_REG;
                    END
                ELSE
                    IF @LIACCION IN (703)
                        BEGIN
                            DECLARE @LIESTADO_REG AS INT = COALESCE (TRY_CAST (NULLIF (@LXDATOSX.value('(/request/stateId/text())[1]', 'nvarchar(4000)'), N'') AS INT), 1);
                            IF @LIESTADO_REG NOT IN (0, 1)
                                THROW 51002, N'Estado de proveedor inválido.', 1;
                            DECLARE @LSDOCUME_REG AS NVARCHAR (30) = NULLIF (@LXDATOSX.value('(/request/document/text())[1]', 'nvarchar(30)'), N''), @LSCONTAC_REG AS NVARCHAR (150) = NULLIF (@LXDATOSX.value('(/request/contact/text())[1]', 'nvarchar(150)'), N''), @LSCORREO_REG AS NVARCHAR (150) = NULLIF (@LXDATOSX.value('(/request/email/text())[1]', 'nvarchar(150)'), N''), @LSTELEFO_REG AS NVARCHAR (40) = NULLIF (@LXDATOSX.value('(/request/phone/text())[1]', 'nvarchar(40)'), N''), @LSDIRECC_REG AS NVARCHAR (250) = NULLIF (@LXDATOSX.value('(/request/address/text())[1]', 'nvarchar(250)'), N'');
                            IF @LIIDREGI_REG IS NULL
                                BEGIN
                                    INSERT  INV.TERCERO (DOCUMENTO, NOMBRE, CONTACTO, CORREO, TELEFONO, DIRECCION, ESTADO_REGISTRO)
                                    VALUES             (@LSDOCUME_REG, @LSNOMBRE_REG, @LSCONTAC_REG, @LSCORREO_REG, @LSTELEFO_REG, @LSDIRECC_REG, @LIESTADO_REG);
                                    SET @LINUEVO_REG = SCOPE_IDENTITY();
                                END
                            ELSE
                                BEGIN
                                    UPDATE INV.TERCERO
                                    SET    DOCUMENTO       = @LSDOCUME_REG,
                                           NOMBRE          = @LSNOMBRE_REG,
                                           CONTACTO        = @LSCONTAC_REG,
                                           CORREO          = @LSCORREO_REG,
                                           TELEFONO        = @LSTELEFO_REG,
                                           DIRECCION       = @LSDIRECC_REG,
                                           ESTADO_REGISTRO = @LIESTADO_REG
                                    WHERE  ID_TERCERO = @LIIDREGI_REG
                                           AND ESTADO_REGISTRO <> 2;
                                    IF @@ROWCOUNT = 0
                                        THROW 51004, N'Proveedor inexistente.', 1;
                                    SET @LINUEVO_REG = @LIIDREGI_REG;
                                END
                        END
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                VALUES            (@LIUSUARI, @LIPERMIS_REG / 10, @LIACCION, @LINUEVO_REG);
                COMMIT TRANSACTION;
                SET @LINUMRES = @LINUEVO_REG;
                IF @LBDEVOLV = 1
                    SELECT @LINUEVO_REG AS id;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0
                    ROLLBACK;
                THROW;
            END CATCH
            RETURN;
        END
END
GO
IF OBJECT_ID(N'INV.SQL_INGRESO',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_INGRESO AS RETURN;');
GO

/*
 PROCEDIMIENTO : INV.SQL_INGRESO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.SQL_INGRESO
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LXDATOSX        XML=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 3)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: REGISTRAR INGRESO; 3: ANULAR INGRESO
    IF @LITIPSQL IN (1, 3)
        BEGIN
            DECLARE @LIACCION AS INT = CASE @LITIPSQL WHEN 1 THEN 704 WHEN 3 THEN 1403 END;
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            SET NOCOUNT ON;
            SET XACT_ABORT ON;
            IF @LXDATOSX IS NULL
               OR @LXDATOSX.value('count(/request)', 'int') <> 1
                THROW 51002, N'Payload inválido.', 1;
            DECLARE @LIPERMIS_REG AS INT = CASE WHEN @LIACCION = 202 THEN 302 WHEN @LIACCION = 703 THEN 1302 WHEN @LIACCION = 704 THEN 1402 WHEN @LIACCION IN (1103, 1104) THEN 1102 ELSE @LIACCION END;
            IF SEC.fnTienePermiso(@LIUSUARI, @LIPERMIS_REG) = 0
                THROW 51003, N'Permiso insuficiente.', 1;
            DECLARE @LIIDREGI_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/id/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIACTIVO_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/assetId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIUBICAC_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LSNOMBRE_REG AS NVARCHAR (200) = NULLIF (@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(4000)'), N''), @LINUEVO_REG AS BIGINT, @LITIPS01_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/typeId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LITERCER_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
            IF @LIIDREGI_REG IS NOT NULL
               AND @LIACCION IN (202, 502, 703)
               AND SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                THROW 51003, N'Editar registros está reservado al Administrador.', 1;
            BEGIN TRY
                BEGIN TRANSACTION;
                IF @LIACCION IN (1403)
                    BEGIN
                        IF SEC.fnEsAdministrador(@LIUSUARI) = 0
                           OR SEC.fnTienePermiso(@LIUSUARI, 1401) = 0
                            THROW 51003, N'Solo el Administrador puede anular ingresos.', 1;
                        DECLARE @LIANULAE_REG AS INT, @LIANULAT_REG AS INT, @LIANULAN_REG AS INT, @LIANUL01_REG AS INT, @LSANULAB_REG AS NVARCHAR (600);
                        SELECT @LIANULAE_REG = ESTADO_REGISTRO,
                               @LIANULAT_REG = ID_TIPO_MOVIMIENTO
                        FROM   INV.OPERACION WITH (UPDLOCK, HOLDLOCK)
                        WHERE  ID_OPERACION = @LIIDREGI_REG;
                        IF @LIANULAE_REG IS NULL
                            THROW 51004, N'Ingreso inexistente.', 1;
                        IF @LIANULAE_REG <> 1
                            THROW 51009, N'El ingreso ya fue anulado.', 1;
                        IF NOT EXISTS (SELECT 1
                                       FROM   INV.TIPO_MOVIMIENTO
                                       WHERE  ID_TIPO_MOVIMIENTO = @LIANULAT_REG
                                              AND MODO = 1)
                            THROW 51002, N'El registro no corresponde a un ingreso.', 1;
                        IF NOT EXISTS (SELECT 1
                                       FROM   SEC.USUARIO_ALCANCE
                                       WHERE  ID_USUARIO = @LIUSUARI
                                              AND ID_UBICACION IS NULL)
                           AND NOT EXISTS (SELECT 1
                                           FROM   INV.OPERACION_DETALLE AS d
                                                  INNER JOIN
                                                  INV.ACTIVO AS a
                                                  ON a.ID_DETALLE_INGRESO = d.ID_DETALLE
                                           WHERE  d.ID_OPERACION = @LIIDREGI_REG
                                                  AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1)
                            THROW 51003, N'Ingreso fuera de su alcance.', 1;
                        SELECT @LIANUL01_REG = ISNULL(SUM(CANTIDAD), 0)
                        FROM   INV.OPERACION_DETALLE WITH (UPDLOCK, HOLDLOCK)
                        WHERE  ID_OPERACION = @LIIDREGI_REG;
                        SELECT @LIANULAN_REG = COUNT(*)
                        FROM   INV.ACTIVO AS a WITH (UPDLOCK, HOLDLOCK)
                               INNER JOIN
                               INV.OPERACION_DETALLE AS d
                               ON d.ID_DETALLE = a.ID_DETALLE_INGRESO
                        WHERE  d.ID_OPERACION = @LIIDREGI_REG;
                        IF @LIANULAN_REG <> @LIANUL01_REG
                            THROW 51009, N'El ingreso tiene unidades pendientes de registrar; no se puede anular.', 1;
                        IF EXISTS (SELECT 1
                                   FROM   INV.ACTIVO AS a
                                          INNER JOIN
                                          INV.OPERACION_DETALLE AS d
                                          ON d.ID_DETALLE = a.ID_DETALLE_INGRESO
                                   WHERE  d.ID_OPERACION = @LIIDREGI_REG
                                          AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 0)
                            THROW 51003, N'No tiene alcance sobre todas las unidades del ingreso.', 1;
                        SELECT   TOP (1) @LSANULAB_REG = INV.fnBloqueoAnulacionActivo(a.ID_ACTIVO)
                        FROM     INV.ACTIVO AS a
                                 INNER JOIN
                                 INV.OPERACION_DETALLE AS d
                                 ON d.ID_DETALLE = a.ID_DETALLE_INGRESO
                        WHERE    d.ID_OPERACION = @LIIDREGI_REG
                                 AND INV.fnBloqueoAnulacionActivo(a.ID_ACTIVO) IS NOT NULL
                        ORDER BY a.ID_ACTIVO;
                        IF @LSANULAB_REG IS NOT NULL
                            THROW 51009, @LSANULAB_REG, 1;
                        UPDATE a
                        SET    ESTADO_REGISTRO = 2
                        FROM   INV.ACTIVO AS a
                               INNER JOIN
                               INV.OPERACION_DETALLE AS d
                               ON d.ID_DETALLE = a.ID_DETALLE_INGRESO
                        WHERE  d.ID_OPERACION = @LIIDREGI_REG;
                        UPDATE INV.OPERACION
                        SET    ESTADO_REGISTRO = 2
                        WHERE  ID_OPERACION = @LIIDREGI_REG;
                        INSERT INV.KARDEX_MOVIMIENTO (ID_ACTIVO, ID_TIPO_MOVIMIENTO, ID_UBICACION_ORIGEN, ORIGEN_HISTORICO, DESTINO_HISTORICO, ID_USUARIO_EJECUTA, ID_ESTADO_EVENTO, OBSERVACIONES)
                        SELECT a.ID_ACTIVO,
                               8,
                               a.ID_UBICACION_ACTUAL,
                               INV.fnRutaUbicacion(a.ID_UBICACION_ACTUAL),
                               N'Ingreso anulado',
                               @LIUSUARI,
                               2,
                               N'Anulación del ingreso ' + (SELECT CODIGO_INGRESO
                                                            FROM   INV.OPERACION
                                                            WHERE  ID_OPERACION = @LIIDREGI_REG) + N'. Se conservan ID, código patrimonial y QR.'
                        FROM   INV.ACTIVO AS a
                               INNER JOIN
                               INV.OPERACION_DETALLE AS d
                               ON d.ID_DETALLE = a.ID_DETALLE_INGRESO
                        WHERE  d.ID_OPERACION = @LIIDREGI_REG;
                        SET @LINUEVO_REG = @LIIDREGI_REG;
                    END
                ELSE
                    IF @LIACCION IN (704)
                        BEGIN
                            IF NOT EXISTS (SELECT 1
                                           FROM   INV.TERCERO WITH (HOLDLOCK)
                                           WHERE  ID_TERCERO = @LITERCER_REG
                                                  AND ESTADO_REGISTRO = 1)
                                THROW 51002, N'El proveedor o institución no existe o está inactivo.', 1;
                            IF NOT EXISTS (SELECT 1
                                           FROM   INV.TIPO_MOVIMIENTO
                                           WHERE  ID_TIPO_MOVIMIENTO = @LITIPS01_REG
                                                  AND MODO = 1)
                                THROW 51002, N'Tipo de ingreso inválido.', 1;
                            IF NOT EXISTS (SELECT 1
                                           FROM   @LXDATOSX.nodes('/request/lines/item') AS x(n))
                                THROW 51002, N'Agregue productos al ingreso.', 1;
                            IF EXISTS (SELECT 1
                                       FROM   @LXDATOSX.nodes('/request/documentIds/item') AS d(n)
                                              LEFT OUTER JOIN
                                              DOC.DOCUMENTO AS doc
                                              ON doc.ID_DOCUMENTO = d.n.value('(text())[1]', 'int')
                                       WHERE  doc.ID_DOCUMENTO IS NULL
                                              OR doc.ID_TERCERO <> @LITERCER_REG
                                              OR NOT (doc.ID_USUARIO = @LIUSUARI
                                                      OR EXISTS (SELECT 1
                                                                 FROM   SEC.USUARIO_ALCANCE
                                                                 WHERE  ID_USUARIO = @LIUSUARI
                                                                        AND ID_UBICACION IS NULL)))
                                THROW 51003, N'Documento inexistente, de otro emisor o sin acceso.', 1;
                            DECLARE @LIINGRES_REG AS INT, @LSINGRES_REG AS VARCHAR (24);
                            SELECT @LIINGRES_REG = ULTIMO + 1
                            FROM   INV.CORRELATIVO_INGRESO WITH (UPDLOCK, HOLDLOCK)
                            WHERE  ID = 1;
                            UPDATE INV.CORRELATIVO_INGRESO
                            SET    ULTIMO = @LIINGRES_REG
                            WHERE  ID = 1;
                            SET @LSINGRES_REG = INV.fnCodigoIngreso(@LIINGRES_REG);
                            INSERT  INV.OPERACION (CODIGO_INGRESO, ID_TIPO_MOVIMIENTO, ID_TERCERO, FECHA, OBSERVACIONES, ID_USUARIO)
                            VALUES               (@LSINGRES_REG, @LITIPS01_REG, @LITERCER_REG, NULLIF (@LXDATOSX.value('(/request/date/text())[1]', 'nvarchar(4000)'), N''), NULLIF (@LXDATOSX.value('(/request/reason/text())[1]', 'nvarchar(4000)'), N''), @LIUSUARI);
                            SET @LINUEVO_REG = SCOPE_IDENTITY();
                            INSERT INV.OPERACION_DETALLE (ID_OPERACION, ID_ITEM, CANTIDAD, VALOR_UNITARIO)
                            SELECT @LINUEVO_REG,
                                   productId,
                                   quantity,
                                   unitPrice
                            FROM   (SELECT x.n.value('(productId/text())[1]', 'int') AS productId,
                                           x.n.value('(quantity/text())[1]', 'int') AS quantity,
                                           TRY_CAST (NULLIF (x.n.value('(unitPrice/text())[1]', 'nvarchar(50)'), N'') AS DECIMAL (18, 2)) AS unitPrice
                                    FROM   @LXDATOSX.nodes('/request/lines/item') AS x(n)) AS lineas;
                            INSERT DOC.OPERACION_DOCUMENTO
                            SELECT @LINUEVO_REG,
                                   d.n.value('(text())[1]', 'int')
                            FROM   @LXDATOSX.nodes('/request/documentIds/item') AS d(n);
                        END
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                VALUES            (@LIUSUARI, @LIPERMIS_REG / 10, @LIACCION, @LINUEVO_REG);
                COMMIT TRANSACTION;
                SET @LINUMRES = @LINUEVO_REG;
                IF @LBDEVOLV = 1
                    SELECT @LINUEVO_REG AS id;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0
                    ROLLBACK;
                THROW;
            END CATCH
            RETURN;
        END
END
GO
IF OBJECT_ID(N'SEC.SQL_ROL',N'P') IS NULL EXEC(N'CREATE PROCEDURE SEC.SQL_ROL AS RETURN;');
GO

/*
 PROCEDIMIENTO : SEC.SQL_ROL
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE SEC.SQL_ROL
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LXDATOSX        XML=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: GUARDAR ROL Y PERMISOS
    IF @LITIPSQL IN (1)
        BEGIN
            DECLARE @LIACCION AS INT = CASE @LITIPSQL WHEN 1 THEN 1002 END;
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            SET NOCOUNT ON;
            SET XACT_ABORT ON;
            IF @LXDATOSX IS NULL
               OR @LXDATOSX.value('count(/request)', 'int') <> 1
                THROW 51002, N'Payload inválido.', 1;
            DECLARE @LIPERMIS_REG AS INT = CASE WHEN @LIACCION = 202 THEN 302 WHEN @LIACCION = 703 THEN 1302 WHEN @LIACCION = 704 THEN 1402 WHEN @LIACCION IN (1103, 1104) THEN 1102 ELSE @LIACCION END;
            IF SEC.fnTienePermiso(@LIUSUARI, @LIPERMIS_REG) = 0
                THROW 51003, N'Permiso insuficiente.', 1;
            DECLARE @LIIDREGI_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/id/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIACTIVO_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/assetId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIUBICAC_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LSNOMBRE_REG AS NVARCHAR (200) = NULLIF (@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(4000)'), N''), @LINUEVO_REG AS BIGINT, @LITIPS01_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/typeId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LITERCER_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
            IF @LIIDREGI_REG IS NOT NULL
               AND @LIACCION IN (202, 502, 703)
               AND SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                THROW 51003, N'Editar registros está reservado al Administrador.', 1;
            BEGIN TRY
                BEGIN TRANSACTION;
                IF @LIACCION IN (1002)
                    BEGIN
                        DECLARE @LIALOCK_REG AS INT;
                        EXECUTE @LIALOCK_REG = sys.sp_getapplock @Resource = 'GUI_SEGURIDAD', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
                        IF @LIALOCK_REG < 0
                            THROW 51009, N'Seguridad en modificación.', 1;
                        IF @LIIDREGI_REG = 1
                            THROW 51002, N'El rol de recuperación no se modifica; cree otro rol administrativo.', 1;
                        IF @LIIDREGI_REG IS NULL
                            BEGIN
                                INSERT  SEC.ROL (NOMBRE)
                                VALUES         (@LSNOMBRE_REG);
                                SET @LIIDREGI_REG = SCOPE_IDENTITY();
                            END
                        ELSE
                            UPDATE SEC.ROL
                            SET    NOMBRE = @LSNOMBRE_REG
                            WHERE  ID_ROL = @LIIDREGI_REG;
                        IF NOT EXISTS (SELECT 1
                                       FROM   SEC.ROL
                                       WHERE  ID_ROL = @LIIDREGI_REG)
                            THROW 51004, N'Rol inexistente.', 1;
                        DELETE SEC.ROL_PERMISO
                        WHERE  ID_ROL = @LIIDREGI_REG;
                        INSERT SEC.ROL_PERMISO
                        SELECT @LIIDREGI_REG,
                               x.n.value('(text())[1]', 'int')
                        FROM   @LXDATOSX.nodes('/request/permissionIds/item') AS x(n);
                        SET @LINUEVO_REG = @LIIDREGI_REG;
                    END
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                VALUES            (@LIUSUARI, @LIPERMIS_REG / 10, @LIACCION, @LINUEVO_REG);
                COMMIT TRANSACTION;
                SET @LINUMRES = @LINUEVO_REG;
                IF @LBDEVOLV = 1
                    SELECT @LINUEVO_REG AS id;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0
                    ROLLBACK;
                THROW;
            END CATCH
            RETURN;
        END
END
GO
IF OBJECT_ID(N'SYST.SQL_PARAMETRO',N'P') IS NULL EXEC(N'CREATE PROCEDURE SYST.SQL_PARAMETRO AS RETURN;');
GO

/*
 PROCEDIMIENTO : SYST.SQL_PARAMETRO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE SYST.SQL_PARAMETRO
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LXDATOSX        XML=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: REGISTRAR PARÁMETRO
    IF @LITIPSQL IN (1)
        BEGIN
            DECLARE @LIACCION AS INT = CASE @LITIPSQL WHEN 1 THEN 1102 END;
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            SET NOCOUNT ON;
            SET XACT_ABORT ON;
            IF @LXDATOSX IS NULL
               OR @LXDATOSX.value('count(/request)', 'int') <> 1
                THROW 51002, N'Payload inválido.', 1;
            DECLARE @LIPERMIS_REG AS INT = CASE WHEN @LIACCION = 202 THEN 302 WHEN @LIACCION = 703 THEN 1302 WHEN @LIACCION = 704 THEN 1402 WHEN @LIACCION IN (1103, 1104) THEN 1102 ELSE @LIACCION END;
            IF SEC.fnTienePermiso(@LIUSUARI, @LIPERMIS_REG) = 0
                THROW 51003, N'Permiso insuficiente.', 1;
            DECLARE @LIIDREGI_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/id/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIACTIVO_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/assetId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIUBICAC_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LSNOMBRE_REG AS NVARCHAR (200) = NULLIF (@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(4000)'), N''), @LINUEVO_REG AS BIGINT, @LITIPS01_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/typeId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LITERCER_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
            IF @LIIDREGI_REG IS NOT NULL
               AND @LIACCION IN (202, 502, 703)
               AND SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                THROW 51003, N'Editar registros está reservado al Administrador.', 1;
            BEGIN TRY
                BEGIN TRANSACTION;
                IF @LIACCION IN (1102)
                    BEGIN
                        INSERT  SYST.PARAMETRO_VALOR (ID_PARAMETRO_TIPO, VALOR_CODIGO, VALOR_TEXTO)
                        VALUES                      (NULLIF (@LXDATOSX.value('(/request/groupId/text())[1]', 'nvarchar(4000)'), N''), NULLIF (@LXDATOSX.value('(/request/code/text())[1]', 'nvarchar(4000)'), N''), @LSNOMBRE_REG);
                        SET @LINUEVO_REG = SCOPE_IDENTITY();
                    END
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                VALUES            (@LIUSUARI, @LIPERMIS_REG / 10, @LIACCION, @LINUEVO_REG);
                COMMIT TRANSACTION;
                SET @LINUMRES = @LINUEVO_REG;
                IF @LBDEVOLV = 1
                    SELECT @LINUEVO_REG AS id;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0
                    ROLLBACK;
                THROW;
            END CATCH
            RETURN;
        END
END
GO
IF OBJECT_ID(N'INV.SQL_FAMILIA',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.SQL_FAMILIA AS RETURN;');
GO

/*
 PROCEDIMIENTO : INV.SQL_FAMILIA
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.SQL_FAMILIA
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LXDATOSX        XML=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 1: REGISTRAR FAMILIA DE PRODUCTO
    IF @LITIPSQL IN (1)
        BEGIN
            DECLARE @LIACCION AS INT = CASE @LITIPSQL WHEN 1 THEN 1103 END;
            IF @LIUSUARI IS NULL
               OR @LIUSUARI <= 0
                THROW 51003, N'Sesión no válida.', 1;
            SET NOCOUNT ON;
            SET XACT_ABORT ON;
            IF @LXDATOSX IS NULL
               OR @LXDATOSX.value('count(/request)', 'int') <> 1
                THROW 51002, N'Payload inválido.', 1;
            DECLARE @LIPERMIS_REG AS INT = CASE WHEN @LIACCION = 202 THEN 302 WHEN @LIACCION = 703 THEN 1302 WHEN @LIACCION = 704 THEN 1402 WHEN @LIACCION IN (1103, 1104) THEN 1102 ELSE @LIACCION END;
            IF SEC.fnTienePermiso(@LIUSUARI, @LIPERMIS_REG) = 0
                THROW 51003, N'Permiso insuficiente.', 1;
            DECLARE @LIIDREGI_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/id/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIACTIVO_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/assetId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LIUBICAC_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/locationId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LSNOMBRE_REG AS NVARCHAR (200) = NULLIF (@LXDATOSX.value('(/request/name/text())[1]', 'nvarchar(4000)'), N''), @LINUEVO_REG AS BIGINT, @LITIPS01_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/typeId/text())[1]', 'nvarchar(4000)'), N'') AS INT), @LITERCER_REG AS INT = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(4000)'), N'') AS INT);
            IF @LIIDREGI_REG IS NOT NULL
               AND @LIACCION IN (202, 502, 703)
               AND SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                THROW 51003, N'Editar registros está reservado al Administrador.', 1;
            BEGIN TRY
                BEGIN TRANSACTION;
                IF @LIACCION IN (1103)
                    BEGIN
                        IF NOT EXISTS (SELECT 1
                                       FROM   SYST.PARAMETRO_VALOR
                                       WHERE  ID_PARAMETRO_VALOR = TRY_CAST (NULLIF (@LXDATOSX.value('(/request/categoryId/text())[1]', 'nvarchar(4000)'), N'') AS INT)
                                              AND ID_PARAMETRO_TIPO = 1)
                            THROW 51002, N'Categoría inválida.', 1;
                        INSERT  INV.FAMILIA_PRODUCTO (NOMBRE, ID_CATEGORIA_PARAM)
                        VALUES                      (@LSNOMBRE_REG, NULLIF (@LXDATOSX.value('(/request/categoryId/text())[1]', 'nvarchar(4000)'), N''));
                        SET @LINUEVO_REG = SCOPE_IDENTITY();
                    END
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                VALUES            (@LIUSUARI, @LIPERMIS_REG / 10, @LIACCION, @LINUEVO_REG);
                COMMIT TRANSACTION;
                SET @LINUMRES = @LINUEVO_REG;
                IF @LBDEVOLV = 1
                    SELECT @LINUEVO_REG AS id;
            END TRY
            BEGIN CATCH
                IF @@TRANCOUNT > 0
                    ROLLBACK;
                THROW;
            END CATCH
            RETURN;
        END
END
GO

/*
 PROCEDIMIENTO : INV.SQL_INVENTARIO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE [INV].[SQL_INVENTARIO]
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LXDATOSX        XML=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- 1: INVENTARIO REGISTRAR
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 302) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 1402) = 0
                    THROW 51003, N'Necesita permisos para registrar inventario e ingresos.', 1;
                DECLARE @LGCLAVE AS UNIQUEIDENTIFIER = TRY_CAST (@LXDATOSX.value('(/request/idempotencyKey/text())[1]', 'nvarchar(50)') AS UNIQUEIDENTIFIER), @LIUBICAC AS INT = @LXDATOSX.value('(/request/locationId/text())[1]', 'int'), @LITERCER AS INT = TRY_CAST (@LXDATOSX.value('(/request/institutionId/text())[1]', 'nvarchar(20)') AS INT), @LIRESPON AS INT = TRY_CAST (@LXDATOSX.value('(/request/responsibleId/text())[1]', 'nvarchar(20)') AS INT), @LIOPERAC AS BIGINT, @LINUEVO AS BIGINT, @LIBLOQUE AS INT, @LXXML AS XML, @LXDOCUME AS XML, @LXLINEAS AS XML, @LSRECURS AS NVARCHAR (255), @LIORDINA AS INT, @LIFAMILI AS INT, @LIPRODUC AS INT, @LICANTID AS INT, @LIN AS INT, @LIDETALL AS INT, @LXLINEA AS XML, @LSSERIE AS NVARCHAR (100), @LXESPECI AS XML, @LSNOMBRE AS NVARCHAR (200), @LSMARCA AS NVARCHAR (80), @LSMODELO AS NVARCHAR (80);
                IF @LGCLAVE IS NULL
                   OR @LXDATOSX.value('count(/request/lines/item)', 'int') NOT BETWEEN 1 AND 100
                    THROW 51002, N'Recepción inválida.', 1;
                IF NOT EXISTS (SELECT 1
                               FROM   SEC.fnUbicaciones(@LIUSUARI)
                               WHERE  ID_UBICACION = @LIUBICAC)
                    THROW 51003, N'Ubicación fuera de su alcance.', 1;
                IF (@LITERCER IS NULL
                    AND @LXDATOSX.exist('/request/newInstitution') = 0)
                   OR (@LITERCER IS NOT NULL
                       AND @LXDATOSX.exist('/request/newInstitution') = 1)
                    THROW 51002, N'Seleccione un proveedor o registre uno nuevo.', 1;
                IF @LIRESPON IS NOT NULL
                   AND NOT EXISTS (SELECT 1
                                   FROM   SEC.USUARIO
                                   WHERE  ID_USUARIO = @LIRESPON
                                          AND ESTADO_REGISTRO = 1)
                    THROW 51002, N'Responsable inexistente o inactivo.', 1;
                DECLARE @LTFILAS TABLE (
                    ordinal  INT             IDENTITY PRIMARY KEY,
                    familia  INT            ,
                    producto INT            ,
                    cantidad INT            ,
                    precio   DECIMAL (18, 2),
                    datos    XML            );
                INSERT @LTFILAS (familia, producto, cantidad, precio, datos)
                SELECT n.value('(familyId/text())[1]', 'int'),
                       TRY_CAST (n.value('(productId/text())[1]', 'nvarchar(20)') AS INT),
                       n.value('(quantity/text())[1]', 'int'),
                       TRY_CAST (NULLIF (n.value('(unitPrice/text())[1]', 'nvarchar(50)'), N'') AS DECIMAL (18, 2)),
                       n.query('.')
                FROM   @LXDATOSX.nodes('/request/lines/item') AS x(n);
                IF EXISTS (SELECT 1
                           FROM   @LTFILAS
                           WHERE  cantidad NOT BETWEEN 1 AND 1000
                                  OR precio < 0)
                   OR (SELECT SUM(cantidad)
                       FROM   @LTFILAS) > 1000
                    THROW 51002, N'Registre entre 1 y 1000 unidades por recepción.', 1;
                IF EXISTS (SELECT 1
                           FROM   @LTFILAS
                           WHERE  datos.value('count(/item/serials/item)', 'int') NOT IN (0, cantidad))
                    THROW 51002, N'Indique una serie por unidad o deje la lista vacía.', 1;
                IF EXISTS (SELECT   serie
                           FROM     (SELECT LTRIM(RTRIM(s.n.value('(text())[1]', 'nvarchar(100)'))) AS serie
                                     FROM   @LTFILAS AS f CROSS APPLY f.datos.nodes('/item/serials/item') AS s(n)) AS series
                           WHERE    NULLIF (serie, N'') IS NOT NULL
                           GROUP BY serie
                           HAVING   COUNT(*) > 1)
                    THROW 51002, N'No repita números de serie.', 1;
                BEGIN TRY
                    BEGIN TRANSACTION;
                    SET @LSRECURS = N'INVENTARIO:' + CONVERT (NVARCHAR (36), @LGCLAVE);
                    EXECUTE @LIBLOQUE = sys.sp_getapplock @Resource = @LSRECURS, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
                    IF @LIBLOQUE < 0
                        THROW 51009, N'La recepción se está procesando; reintente.', 1;
                    IF EXISTS (SELECT 1
                               FROM   INV.REGISTRO_LOTE
                               WHERE  CLAVE = @LGCLAVE)
                        BEGIN
                            IF EXISTS (SELECT 1
                                       FROM   INV.REGISTRO_LOTE AS l
                                              INNER JOIN
                                              INV.OPERACION AS o
                                              ON o.ID_OPERACION = l.ID_OPERACION
                                       WHERE  l.CLAVE = @LGCLAVE
                                              AND o.ESTADO_REGISTRO = 2)
                                THROW 51009, N'El ingreso de esta petición fue anulado; no se puede reactivar mediante un reintento.', 1;
                            IF NOT EXISTS (SELECT 1
                                           FROM   INV.REGISTRO_LOTE
                                           WHERE  CLAVE = @LGCLAVE
                                                  AND ID_USUARIO = @LIUSUARI
                                                  AND ID_OPERACION IS NOT NULL
                                                  AND CONVERT (NVARCHAR (MAX), DATOS) = CONVERT (NVARCHAR (MAX), @LXDATOSX))
                                THROW 51009, N'La clave ya pertenece a otra solicitud.', 1;
                        END
                    ELSE
                        BEGIN
                            INSERT  INV.REGISTRO_LOTE (CLAVE, ID_USUARIO, DATOS)
                            VALUES                   (@LGCLAVE, @LIUSUARI, @LXDATOSX);
                            IF @LITERCER IS NULL
                                BEGIN
                                    IF @LXDATOSX.exist('/request/newInstitution/id') = 1
                                       OR @LXDATOSX.value('(/request/newInstitution/stateId/text())[1]', 'nvarchar(20)') NOT IN (N'', N'1')
                                        THROW 51002, N'El proveedor nuevo debe estar activo y sin ID previo.', 1;
                                    SET @LXXML = (SELECT @LXDATOSX.query('/request/newInstitution/*')
                                                  FOR    XML PATH ('request'), TYPE);
                                    EXECUTE INV.SQL_PROVEEDOR @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXXML, @LINUMRES = @LINUEVO OUTPUT, @LBDEVOLV = 0;
                                    SET @LITERCER = CONVERT (INT, @LINUEVO);
                                END
                            DECLARE modelos CURSOR LOCAL FAST_FORWARD
                                FOR SELECT   ordinal,
                                             familia,
                                             producto,
                                             datos
                                    FROM     @LTFILAS
                                    ORDER BY familia, ordinal;
                            OPEN modelos;
                            FETCH NEXT FROM modelos INTO @LIORDINA, @LIFAMILI, @LIPRODUC, @LXLINEA;
                            WHILE @@FETCH_STATUS = 0
                                BEGIN
                                    IF NOT EXISTS (SELECT 1
                                                   FROM   INV.FAMILIA_PRODUCTO
                                                   WHERE  ID_FAMILIA = @LIFAMILI
                                                          AND ESTADO_REGISTRO = 1)
                                        THROW 51002, N'Tipo de producto inexistente o inactivo.', 1;
                                    IF @LIPRODUC IS NULL
                                        BEGIN
                                            SET @LSNOMBRE = NULLIF (LTRIM(RTRIM(@LXLINEA.value('(/item/name/text())[1]', 'nvarchar(200)'))), N'');
                                            SET @LSMARCA = NULLIF (LTRIM(RTRIM(@LXLINEA.value('(/item/brand/text())[1]', 'nvarchar(80)'))), N'');
                                            SET @LSMODELO = NULLIF (LTRIM(RTRIM(@LXLINEA.value('(/item/model/text())[1]', 'nvarchar(80)'))), N'');
                                            IF @LSNOMBRE IS NULL
                                                THROW 51002, N'Indique el nombre del producto.', 1;
                                            SET @LSRECURS = N'MODELO:' + CONVERT (NVARCHAR (20), @LIFAMILI);
                                            EXECUTE @LIBLOQUE = sys.sp_getapplock @Resource = @LSRECURS, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
                                            IF @LIBLOQUE < 0
                                                THROW 51009, N'El tipo se está modificando; reintente.', 1;
                                            SELECT @LIPRODUC = MIN(ID_ITEM)
                                            FROM   INV.ITEM
                                            WHERE  ID_FAMILIA = @LIFAMILI
                                                   AND ESTADO_REGISTRO = 1
                                                   AND DESCRIPCION = @LSNOMBRE
                                                   AND ISNULL(MARCA, N'') = ISNULL(@LSMARCA, N'')
                                                   AND ISNULL(MODELO, N'') = ISNULL(@LSMODELO, N'');
                                            IF @LIPRODUC IS NULL
                                                BEGIN
                                                    SET @LXXML = (SELECT @LSNOMBRE AS name,
                                                                         @LSMARCA AS brand,
                                                                         @LSMODELO AS model,
                                                                         @LIFAMILI AS familyId
                                                                  FOR    XML PATH ('request'), TYPE);
                                                    EXECUTE INV.SQL_PRODUCTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXXML, @LINUMRES = @LINUEVO OUTPUT, @LBDEVOLV = 0;
                                                    SET @LIPRODUC = CONVERT (INT, @LINUEVO);
                                                END
                                            UPDATE @LTFILAS
                                            SET    producto = @LIPRODUC
                                            WHERE  ordinal = @LIORDINA;
                                        END
                                    IF NOT EXISTS (SELECT 1
                                                   FROM   INV.ITEM
                                                   WHERE  ID_ITEM = @LIPRODUC
                                                          AND ID_FAMILIA = @LIFAMILI
                                                          AND ESTADO_REGISTRO = 1)
                                        THROW 51002, N'El modelo no pertenece al tipo seleccionado.', 1;
                                    FETCH NEXT FROM modelos INTO @LIORDINA, @LIFAMILI, @LIPRODUC, @LXLINEA;
                                END
                            CLOSE modelos;
                            DEALLOCATE modelos;
                            IF EXISTS (SELECT   producto
                                       FROM     @LTFILAS
                                       GROUP BY producto
                                       HAVING   COUNT(*) > 1)
                                THROW 51002, N'Agrupe las unidades del mismo modelo en una línea.', 1;
                            DECLARE @LTDOCS TABLE (
                                id INT PRIMARY KEY);
                            INSERT @LTDOCS
                            SELECT n.value('(text())[1]', 'int')
                            FROM   @LXDATOSX.nodes('/request/documentIds/item') AS x(n);
                            DECLARE comprobantes CURSOR LOCAL FAST_FORWARD
                                FOR SELECT n.query('.')
                                    FROM   @LXDATOSX.nodes('/request/documents/item') AS x(n);
                            OPEN comprobantes;
                            FETCH NEXT FROM comprobantes INTO @LXLINEA;
                            WHILE @@FETCH_STATUS = 0
                                BEGIN
                                    SET @LXXML = (SELECT @LITERCER AS institutionId,
                                                         @LXLINEA.query('/item/*')
                                                  FOR    XML PATH ('request'), TYPE);
                                    EXECUTE DOC.SQL_DOCUMENTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXXML, @LINUMRES = @LINUEVO OUTPUT, @LBDEVOLV = 0;
                                    INSERT  @LTDOCS
                                    VALUES (CONVERT (INT, @LINUEVO));
                                    FETCH NEXT FROM comprobantes INTO @LXLINEA;
                                END
                            CLOSE comprobantes;
                            DEALLOCATE comprobantes;
                            SET @LXDOCUME = (SELECT   id AS [item]
                                             FROM     @LTDOCS
                                             ORDER BY id
                                             FOR      XML PATH (''), ROOT ('documentIds'), TYPE);
                            SET @LXLINEAS = (SELECT   producto AS productId,
                                                      cantidad AS quantity,
                                                      precio AS unitPrice
                                             FROM     @LTFILAS
                                             ORDER BY ordinal
                                             FOR      XML PATH ('item'), ROOT ('lines'), TYPE);
                            SET @LXXML = (SELECT @LXDATOSX.value('(/request/typeId/text())[1]', 'int') AS typeId,
                                                 @LITERCER AS institutionId,
                                                 @LXDATOSX.value('(/request/date/text())[1]', 'date') AS [date],
                                                 @LXDATOSX.value('(/request/reason/text())[1]', 'nvarchar(500)') AS reason,
                                                 @LXLINEAS,
                                                 @LXDOCUME
                                          FOR    XML PATH ('request'), TYPE);
                            EXECUTE INV.SQL_INGRESO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXXML, @LINUMRES = @LIOPERAC OUTPUT, @LBDEVOLV = 0;
                            UPDATE INV.REGISTRO_LOTE
                            SET    ID_OPERACION = @LIOPERAC
                            WHERE  CLAVE = @LGCLAVE;
                            DECLARE unidades CURSOR LOCAL FAST_FORWARD
                                FOR SELECT   producto,
                                             cantidad,
                                             datos
                                    FROM     @LTFILAS
                                    ORDER BY familia, ordinal;
                            OPEN unidades;
                            FETCH NEXT FROM unidades INTO @LIPRODUC, @LICANTID, @LXLINEA;
                            WHILE @@FETCH_STATUS = 0
                                BEGIN
                                    SELECT @LIDETALL = ID_DETALLE
                                    FROM   INV.OPERACION_DETALLE
                                    WHERE  ID_OPERACION = @LIOPERAC
                                           AND ID_ITEM = @LIPRODUC;
                                    SET @LXESPECI = @LXLINEA.query('/item/specifications');
                                    SET @LIN = 1;
                                    WHILE @LIN <= @LICANTID
                                        BEGIN
                                            SET @LSSERIE = NULLIF (LTRIM(RTRIM(@LXLINEA.value('(/item/serials/item[position()=sql:variable("@LIN")]/text())[1]', 'nvarchar(100)'))), N'');
                                            SET @LXXML = (SELECT @LIDETALL AS intakeLineId,
                                                                 @LIUBICAC AS locationId,
                                                                 @LIRESPON AS responsibleId,
                                                                 @LSSERIE AS serial,
                                                                 @LXESPECI
                                                          FOR    XML PATH ('request'), TYPE);
                                            EXECUTE INV.SQL_ACTIVO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXXML, @LINUMRES = @LINUEVO OUTPUT, @LBDEVOLV = 0;
                                            UPDATE INV.ACTIVO
                                            SET    ID_LOTE_REGISTRO = @LGCLAVE
                                            WHERE  ID_ACTIVO = @LINUEVO;
                                            DECLARE @LNPRECIO AS DECIMAL (18, 2) = TRY_CAST (@LXLINEA.value('(/item/unitPrice/text())[1]', 'nvarchar(50)') AS DECIMAL (18, 2)), @LICATEGO AS INT = TRY_CAST (@LXLINEA.value('(/item/accountingCategoryId/text())[1]', 'nvarchar(20)') AS INT), @LSFECHAV AS NVARCHAR (30) = NULLIF (@LXLINEA.value('(/item/availableForUseDate/text())[1]', 'nvarchar(30)'), N''), @LDFECHAV AS DATE;
                                            SET @LDFECHAV = TRY_CAST (@LSFECHAV AS DATE);
                                            IF @LNPRECIO IS NULL
                                               OR @LNPRECIO NOT BETWEEN 0 AND 999999999999.99
                                               OR (@LSFECHAV IS NOT NULL
                                                   AND @LDFECHAV IS NULL)
                                                THROW 51002, N'Indique precio por unidad en PEN y una fecha de uso válida u omítala si está pendiente.', 1;
                                            INSERT INV.ACTIVO_VALORACION (ID_ACTIVO, ID_CATEGORIA, CATEGORIA, CUENTA, REVISION, PRECIO, RESIDUAL, DEPRECIABLE, VIDA_MESES, FECHA_USO, ID_USUARIO)
                                            SELECT @LINUEVO,
                                                   ID_CATEGORIA,
                                                   NOMBRE,
                                                   CUENTA,
                                                   REVISION,
                                                   @LNPRECIO,
                                                   ROUND(@LNPRECIO * RESIDUAL_PORCENTAJE / 100, 2),
                                                   DEPRECIABLE,
                                                   VIDA_MESES,
                                                   @LDFECHAV,
                                                   @LIUSUARI
                                            FROM   INV.POLITICA_DEPRECIACION WITH (HOLDLOCK)
                                            WHERE  ID_CATEGORIA = @LICATEGO;
                                            IF @@ROWCOUNT = 0
                                                THROW 51002, N'Seleccione la categoría contable de cada producto.', 1;
                                            SET @LIN += 1;
                                        END
                                    FETCH NEXT FROM unidades INTO @LIPRODUC, @LICANTID, @LXLINEA;
                                END
                            CLOSE unidades;
                            DEALLOCATE unidades;
                        END
                    COMMIT TRANSACTION;
                    SELECT   a.ID_ACTIVO AS id,
                             a.CODIGO_PATRIMONIAL AS code,
                             a.TOKEN_QR AS token,
                             a.NUMERO_SERIE AS serial,
                             COALESCE (a.NOMBRE_PRODUCTO, i.DESCRIPCION) AS name,
                             f.NOMBRE AS family,
                             l.ID_OPERACION AS intakeId
                    FROM     INV.ACTIVO AS a
                             INNER JOIN
                             INV.ITEM AS i
                             ON i.ID_ITEM = a.ID_ITEM
                             INNER JOIN
                             INV.FAMILIA_PRODUCTO AS f
                             ON f.ID_FAMILIA = i.ID_FAMILIA
                             INNER JOIN
                             INV.REGISTRO_LOTE AS l
                             ON l.CLAVE = a.ID_LOTE_REGISTRO
                    WHERE    l.CLAVE = @LGCLAVE
                             AND SEC.fnPuedeActivo(@LIUSUARI, a.ID_ACTIVO) = 1
                    ORDER BY a.ID_ACTIVO;
                END TRY
                BEGIN CATCH
                    IF @@TRANCOUNT > 0
                        ROLLBACK;
                    THROW;
                END CATCH
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO

/*
 PROCEDIMIENTO : INV.CON_LISTADO
 PROPÓSITO : ADAPTADOR PARA LLAMADORES ANTERIORES
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.CON_LISTADO
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LIOFFSET        INT=0,
    @LITOMAR         INT=11
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (10, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 10: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 10
        BEGIN
            EXECUTE INV.CON_RESUMEN @LIUSUARI = @LIUSUARI, @LITIPSQL = 3, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 30: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 30
        BEGIN
            EXECUTE INV.CON_ACTIVO @LIUSUARI = @LIUSUARI, @LITIPSQL = 7, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 40: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 40
        BEGIN
            EXECUTE INV.CON_MOVIMIENTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 50: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 50
        BEGIN
            EXECUTE INV.CON_UBICACION @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 60: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 60
        BEGIN
            EXECUTE INV.CON_MANTENIMIENTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 70: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 70
        BEGIN
            EXECUTE DOC.CON_DOCUMENTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 80: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 80
        BEGIN
            EXECUTE INV.CON_REPORTE @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 90: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 90
        BEGIN
            EXECUTE SEC.CON_USUARIO @LIUSUARI = @LIUSUARI, @LITIPSQL = 5, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 100: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 100
        BEGIN
            EXECUTE SEC.CON_ROL @LIUSUARI = @LIUSUARI, @LITIPSQL = 2, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 110: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 110
        BEGIN
            EXECUTE INV.CON_CONFIGURACION @LIUSUARI = @LIUSUARI, @LITIPSQL = 3, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 120: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 120
        BEGIN
            EXECUTE AUD.CON_EVENTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 130: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 130
        BEGIN
            EXECUTE INV.CON_PROVEEDOR @LIUSUARI = @LIUSUARI, @LITIPSQL = 2, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
    -- 140: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 140
        BEGIN
            EXECUTE INV.CON_INGRESO @LIUSUARI = @LIUSUARI, @LITIPSQL = 4, @LIOFFSET = @LIOFFSET, @LITOMAR = @LITOMAR;
            RETURN;
        END
END
GO

/*
 PROCEDIMIENTO : INV.SQL_REGISTRO
 PROPÓSITO : ADAPTADOR PARA LLAMADORES ANTERIORES
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
ALTER PROCEDURE INV.SQL_REGISTRO
    @LITIPSQL        INT,
    @LIUSUARI        INT=NULL,
    @LXDATOSX        XML=NULL,
    @LINUMRES        BIGINT=NULL OUTPUT,
    @LBDEVOLV        BIT=1
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (202, 302, 402, 403, 404, 405, 502, 503, 602, 702, 703, 1303, 704, 1403, 1002, 1102, 1103)
        THROW 51002, N'Tipo de operación no válido.', 1;
    -- 202: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 202
        BEGIN
            EXECUTE INV.SQL_PRODUCTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 302: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 302
        BEGIN
            EXECUTE INV.SQL_ACTIVO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 402: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 402
        BEGIN
            EXECUTE INV.SQL_MOVIMIENTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 3, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 403: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 403
        BEGIN
            EXECUTE INV.SQL_MOVIMIENTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 4, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 404: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 404
        BEGIN
            EXECUTE INV.SQL_MOVIMIENTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 5, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 405: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 405
        BEGIN
            EXECUTE INV.SQL_MOVIMIENTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 6, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 502: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 502
        BEGIN
            EXECUTE INV.SQL_UBICACION @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 503: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 503
        BEGIN
            EXECUTE INV.SQL_UBICACION @LIUSUARI = @LIUSUARI, @LITIPSQL = 3, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 602: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 602
        BEGIN
            EXECUTE INV.SQL_MANTENIMIENTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 702: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 702
        BEGIN
            EXECUTE DOC.SQL_DOCUMENTO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 703: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 703
        BEGIN
            EXECUTE INV.SQL_PROVEEDOR @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 1303: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 1303
        BEGIN
            EXECUTE INV.SQL_PROVEEDOR @LIUSUARI = @LIUSUARI, @LITIPSQL = 3, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 704: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 704
        BEGIN
            EXECUTE INV.SQL_INGRESO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 1403: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 1403
        BEGIN
            EXECUTE INV.SQL_INGRESO @LIUSUARI = @LIUSUARI, @LITIPSQL = 3, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 1002: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 1002
        BEGIN
            EXECUTE SEC.SQL_ROL @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 1102: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 1102
        BEGIN
            EXECUTE SYST.SQL_PARAMETRO @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
    -- 1103: ADAPTAR CONTRATO ANTERIOR
    IF @LITIPSQL = 1103
        BEGIN
            EXECUTE INV.SQL_FAMILIA @LIUSUARI = @LIUSUARI, @LITIPSQL = 1, @LXDATOSX = @LXDATOSX, @LINUMRES = @LINUMRES OUTPUT, @LBDEVOLV = @LBDEVOLV;
            RETURN;
        END
END
GO
COMMIT TRANSACTION;
GO
