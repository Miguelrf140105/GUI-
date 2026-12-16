-- REFERENCIA INMUTABLE DE LECTURAS DE LA MIGRACIÓN 46. SOLO PARA GUI_EDIT_TEST_.

/*
    PROCEDIMIENTO : INV.CON_LISTADO
    PROPÓSITO     : CONSULTAS AUTORIZADAS DEL MÓDULO
    TIPOS         : 10, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    Implementación de INV.sp_Listar; conserva validación, alcance y transacción.
    GUI_DASHBOARD_SOLICITUDES
    GUI_FOTO_PROYECCION
    GUI_LISTA_PROVEEDORES_VIGENTES
    GUI_EXCLUIR_ANULADOS
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
ALTER PROCEDURE INV.test47ListadoAnterior
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL,
    @LIOFFSET      INT=0,
    @LITOMAR       INT=11
)
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (10, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        IF @LITIPSQL IN (10, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140)
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, @LITIPSQL * 10 + 1) = 0
                    THROW 51003, N'No tiene permiso para consultar este módulo.', 1;
                -- TIPO 10: OPERACIÓN 10
                IF @LITIPSQL = 10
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
                -- TIPO 30: OPERACIÓN 30
                IF @LITIPSQL = 30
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
                -- TIPO 40: OPERACIÓN 40
                IF @LITIPSQL = 40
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
                -- TIPO 50: OPERACIÓN 50
                IF @LITIPSQL = 50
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
                -- TIPO 60: OPERACIÓN 60
                IF @LITIPSQL = 60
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
                -- TIPO 70: OPERACIÓN 70
                IF @LITIPSQL = 70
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
                -- TIPO 80: OPERACIÓN 80
                IF @LITIPSQL = 80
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
                -- TIPO 90: OPERACIÓN 90
                IF @LITIPSQL = 90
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
                -- TIPO 100: OPERACIÓN 100
                IF @LITIPSQL = 100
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
                -- TIPO 110: OPERACIÓN 110
                IF @LITIPSQL = 110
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
                -- TIPO 120: OPERACIÓN 120
                IF @LITIPSQL = 120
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
                -- TIPO 130: OPERACIÓN 130
                IF @LITIPSQL = 130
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
                -- TIPO 140: OPERACIÓN 140
                IF @LITIPSQL = 140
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
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
