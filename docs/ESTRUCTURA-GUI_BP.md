# Estructura publicada de GUI_BP

Inspección de metadatos de la base principal realizada el 15 de diciembre de 2026, después de las migraciones 42 a 47. No incluye registros ni credenciales.

37 contratos de implementación y 2 adaptadores CON_/SQL_, 41 tablas y 93 relaciones habilitadas y validadas.

## Organización

Angular → servicio Java → DAO → CON_/SQL_ con @LITIPSQL e implementación directa → tablas.

Los contratos CON_/SQL_ contienen las consultas y las operaciones junto con las validaciones de permisos, alcance, auditoría y transacciones. Los nombres sp_ anteriores solo adaptan las llamadas hacia la implementación canónica. Cada @LITIPSQL pertenece al procedimiento que lo declara.

## Procedimientos por entidad

| Esquema | Procedimientos |
|---|---|
| AUD | `CON_EVENTO` |
| DOC | `CON_ADJUNTO`, `CON_DOCUMENTO`, `CON_FOTO`, `SQL_ADJUNTO`, `SQL_DOCUMENTO`, `SQL_FOTO` |
| INV | `CON_ACTIVO`, `CON_CATALOGO`, `CON_CONFIGURACION`, `CON_DEPRECIACION`, `CON_EGRESO`, `CON_INGRESO`, `CON_LISTADO`, `CON_MANTENIMIENTO`, `CON_MOVIMIENTO`, `CON_PROVEEDOR`, `CON_REPORTE`, `CON_RESUMEN`, `CON_SERVICIO`, `CON_UBICACION`, `SQL_ACTIVO`, `SQL_EGRESO`, `SQL_FAMILIA`, `SQL_INGRESO`, `SQL_INVENTARIO`, `SQL_MANTENIMIENTO`, `SQL_MOVIMIENTO`, `SQL_PRODUCTO`, `SQL_PROVEEDOR`, `SQL_REGISTRO`, `SQL_UBICACION`, `SQL_VALORACION` |
| SEC | `CON_ROL`, `CON_USUARIO`, `SQL_RECUPERACION`, `SQL_ROL`, `SQL_USUARIO` |
| SYST | `SQL_PARAMETRO` |

`INV.CON_LISTADO` e `INV.SQL_REGISTRO` son adaptadores de compatibilidad. Java y el alta de inventario llaman directamente a los SP de cada entidad. Los SELECT y DML residen en estos últimos.

## Identificadores y relaciones principales

`INV.ACTIVO.ID_ACTIVO` identifica la unidad; `CODIGO_PATRIMONIAL` es el código de negocio y `TOKEN_QR` identifica su QR. Las relaciones utilizan PK/FK, sin deducirlas de nombres o prefijos.

```mermaid
erDiagram
    ACTIVO ||--o| ACTIVO_VALORACION : tiene
    POLITICA_DEPRECIACION ||--o{ ACTIVO_VALORACION : clasifica
    ACTIVO ||--o{ ACTIVO_EDICION : conserva_correcciones
    USUARIO ||--o{ ACTIVO_EDICION : realiza
```

## Tablas y columnas

PK indica clave primaria; IDENTITY indica numeración interna automática. Una clave primaria puede ser compuesta y no necesita llamarse ID. SQL Server informa ROWVERSION como timestamp en sus metadatos. Las longitudes NVARCHAR se muestran aquí en caracteres.

### AUD.EVENTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_EVENTO` | `BIGINT` | No | PK, IDENTITY |
| `ID_USUARIO` | `INT` | No |  |
| `MODULO` | `INT` | No |  |
| `ACCION` | `INT` | No |  |
| `ID_REGISTRO` | `BIGINT` | Sí |  |
| `FECHA` | `DATETIME2` | No |  |
| `DETALLE` | `NVARCHAR(500)` | Sí |  |

Relaciones:

- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__EVENTO__ID_USUAR__2CF2ADDF`).

### DOC.ADJUNTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_ADJUNTO` | `UNIQUEIDENTIFIER` | No | PK |
| `ID_DOCUMENTO` | `INT` | Sí |  |
| `ID_ACTIVO` | `INT` | Sí |  |
| `NOMBRE` | `NVARCHAR(255)` | No |  |
| `MIME` | `VARCHAR(80)` | No |  |
| `TAMANO` | `INT` | No |  |
| `SHA256` | `CHAR(64)` | No |  |
| `ID_USUARIO` | `INT` | No |  |
| `FECHA` | `DATETIME2` | No |  |

Relaciones:

- `ID_ACTIVO` → `INV.ACTIVO.ID_ACTIVO` (`FK__ADJUNTO__ID_ACTI__2645B050`).
- `ID_DOCUMENTO` → `DOC.DOCUMENTO.ID_DOCUMENTO` (`FK__ADJUNTO__ID_DOCU__25518C17`).
- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__ADJUNTO__ID_USUA__282DF8C2`).

### DOC.DOCUMENTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_DOCUMENTO` | `INT` | No | PK, IDENTITY |
| `ID_TIPO_DOCUMENTO` | `INT` | No |  |
| `ID_TERCERO` | `INT` | No |  |
| `NUMERO` | `NVARCHAR(60)` | No |  |
| `FECHA` | `DATE` | No |  |
| `MONTO` | `DECIMAL(18,2)` | Sí |  |
| `ESTADO_REGISTRO` | `INT` | No |  |
| `ID_USUARIO` | `INT` | No |  |

Relaciones:

- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__DOCUMENTO__ESTAD__6477ECF3`).
- `ID_TERCERO` → `INV.TERCERO.ID_TERCERO` (`FK__DOCUMENTO__ID_TE__619B8048`).
- `ID_TIPO_DOCUMENTO` → `SYST.PARAMETRO_VALOR.ID_PARAMETRO_VALOR` (`FK__DOCUMENTO__ID_TI__60A75C0F`).
- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__DOCUMENTO__ID_US__656C112C`).

### DOC.EGRESO_DOCUMENTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_EGRESO` | `BIGINT` | No | PK |
| `ID_DOCUMENTO` | `INT` | No | PK |

Relaciones:

- `ID_DOCUMENTO` → `DOC.DOCUMENTO.ID_DOCUMENTO` (`FK__EGRESO_DO__ID_DO__6ABAD62E`).
- `ID_EGRESO` → `INV.EGRESO.ID_EGRESO` (`FK__EGRESO_DO__ID_EG__69C6B1F5`).

### DOC.FOTO_PRODUCTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_FOTO` | `UNIQUEIDENTIFIER` | No | PK |
| `ID_ITEM` | `INT` | No |  |
| `ID_USUARIO` | `INT` | No |  |
| `NOMBRE` | `NVARCHAR(200)` | No |  |
| `SHA256` | `CHAR(64)` | No |  |
| `TAMANO` | `INT` | No |  |
| `TAMANO_MINIATURA` | `INT` | No |  |
| `ANCHO` | `INT` | No |  |
| `ALTO` | `INT` | No |  |
| `PRINCIPAL` | `BIT` | No |  |
| `ESTADO_REGISTRO` | `INT` | No |  |
| `FECHA` | `DATETIME2` | No |  |

Relaciones:

- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__FOTO_PROD__ESTAD__7908F585`).
- `ID_ITEM` → `INV.ITEM.ID_ITEM` (`FK__FOTO_PROD__ID_IT__725BF7F6`).
- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__FOTO_PROD__ID_US__73501C2F`).

### DOC.MOVIMIENTO_DOCUMENTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_MOVIMIENTO` | `BIGINT` | No | PK |
| `ID_DOCUMENTO` | `INT` | No | PK |

Relaciones:

- `ID_DOCUMENTO` → `DOC.DOCUMENTO.ID_DOCUMENTO` (`FK__MOVIMIENT__ID_DO__123EB7A3`).
- `ID_MOVIMIENTO` → `INV.MOVIMIENTO.ID_MOVIMIENTO` (`FK__MOVIMIENT__ID_MO__114A936A`).

### DOC.OPERACION_DOCUMENTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_OPERACION` | `INT` | No | PK |
| `ID_DOCUMENTO` | `INT` | No | PK |

Relaciones:

- `ID_DOCUMENTO` → `DOC.DOCUMENTO.ID_DOCUMENTO` (`FK__OPERACION__ID_DO__693CA210`).
- `ID_OPERACION` → `INV.OPERACION.ID_OPERACION` (`FK__OPERACION__ID_OP__68487DD7`).

### INV.ACTIVO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_ACTIVO` | `INT` | No | PK, IDENTITY |
| `TOKEN_QR` | `UNIQUEIDENTIFIER` | No |  |
| `CODIGO_PATRIMONIAL` | `VARCHAR(50)` | No |  |
| `NUMERO_SERIE` | `NVARCHAR(100)` | Sí |  |
| `ID_ITEM` | `INT` | No |  |
| `ID_DETALLE_INGRESO` | `INT` | No |  |
| `ID_UBICACION_ACTUAL` | `INT` | Sí |  |
| `ID_RESPONSABLE` | `INT` | Sí |  |
| `ESTADO_REGISTRO` | `INT` | No |  |
| `CREACION_FECHA` | `DATETIME2` | No |  |
| `VERSION` | `ROWVERSION` | No |  |
| `ID_LOTE_REGISTRO` | `UNIQUEIDENTIFIER` | Sí |  |
| `NOMBRE_PRODUCTO` | `NVARCHAR(200)` | Sí |  |
| `FECHA_ADQUISICION` | `DATE` | Sí |  |

Relaciones:

- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__ACTIVO__ESTADO_R__73BA3083`).
- `ID_DETALLE_INGRESO` → `INV.OPERACION_DETALLE.ID_DETALLE` (`FK__ACTIVO__ID_DETAL__6FE99F9F`).
- `ID_ITEM` → `INV.ITEM.ID_ITEM` (`FK__ACTIVO__ID_ITEM__6EF57B66`).
- `ID_LOTE_REGISTRO` → `INV.REGISTRO_LOTE.CLAVE` (`FK__ACTIVO__ID_LOTE___03BB8E22`).
- `ID_RESPONSABLE` → `SEC.USUARIO.ID_USUARIO` (`FK__ACTIVO__ID_RESPO__71D1E811`).
- `ID_UBICACION_ACTUAL` → `INV.UBICACION.ID_UBICACION` (`FK__ACTIVO__ID_UBICA__70DDC3D8`).

### INV.ACTIVO_EDICION

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `CLAVE` | `UNIQUEIDENTIFIER` | No | PK |
| `ID_ACTIVO` | `INT` | No |  |
| `ID_USUARIO` | `INT` | No |  |
| `MOTIVO` | `NVARCHAR(500)` | No |  |
| `ANTES` | `XML` | No |  |
| `DESPUES` | `XML` | No |  |
| `SOLICITUD` | `XML` | No |  |
| `FECHA` | `DATETIME2` | No |  |

Relaciones:

- `ID_ACTIVO` → `INV.ACTIVO.ID_ACTIVO` (`FK__ACTIVO_ED__ID_AC__3429BB53`).
- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__ACTIVO_ED__ID_US__351DDF8C`).

### INV.ACTIVO_ESPECIFICACION

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_ACTIVO` | `INT` | No | PK |
| `ID_ESPECIFICACION` | `INT` | No | PK |
| `VALOR_TEXTO` | `NVARCHAR(500)` | No |  |

Relaciones:

- `ID_ACTIVO` → `INV.ACTIVO.ID_ACTIVO` (`FK__ACTIVO_ES__ID_AC__7F2BE32F`).
- `ID_ESPECIFICACION` → `INV.ESPECIFICACION_TECNICA.ID_ESPECIFICACION` (`FK__ACTIVO_ES__ID_ES__00200768`).

### INV.ACTIVO_VALORACION

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_ACTIVO` | `INT` | No | PK |
| `ID_CATEGORIA` | `INT` | No |  |
| `CATEGORIA` | `NVARCHAR(120)` | No |  |
| `CUENTA` | `VARCHAR(12)` | No |  |
| `REVISION` | `INT` | No |  |
| `PRECIO` | `DECIMAL(18,2)` | No |  |
| `RESIDUAL` | `DECIMAL(18,2)` | No |  |
| `DEPRECIABLE` | `BIT` | No |  |
| `VIDA_MESES` | `INT` | Sí |  |
| `FECHA_USO` | `DATE` | Sí |  |
| `ID_USUARIO` | `INT` | No |  |
| `FECHA_REGISTRO` | `DATETIME2` | No |  |
| `VERSION_EDICION` | `ROWVERSION` | No |  |

Relaciones:

- `ID_ACTIVO` → `INV.ACTIVO.ID_ACTIVO` (`FK__ACTIVO_VA__ID_AC__26CFC035`).
- `ID_CATEGORIA` → `INV.POLITICA_DEPRECIACION.ID_CATEGORIA` (`FK__ACTIVO_VA__ID_CA__27C3E46E`).
- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__ACTIVO_VA__ID_US__28B808A7`).

### INV.CATEGORIA_ESPECIFICACION

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_CATEGORIA` | `INT` | No | PK |
| `ID_ESPECIFICACION` | `INT` | No | PK |
| `OBLIGATORIO` | `BIT` | No |  |

Relaciones:

- `ID_CATEGORIA` → `SYST.PARAMETRO_VALOR.ID_PARAMETRO_VALOR` (`FK__CATEGORIA__ID_CA__7A672E12`).
- `ID_ESPECIFICACION` → `INV.ESPECIFICACION_TECNICA.ID_ESPECIFICACION` (`FK__CATEGORIA__ID_ES__7B5B524B`).

### INV.CORRELATIVO_EGRESO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID` | `INT` | No | PK |
| `ULTIMO` | `BIGINT` | No |  |

### INV.CORRELATIVO_INGRESO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID` | `INT` | No | PK |
| `ULTIMO` | `INT` | No |  |

### INV.CORRELATIVO_TIPO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_FAMILIA` | `INT` | No | PK |
| `PREFIJO` | `VARCHAR(16)` | No |  |
| `ULTIMO` | `BIGINT` | No |  |

Relaciones:

- `ID_FAMILIA` → `INV.FAMILIA_PRODUCTO.ID_FAMILIA` (`FK__CORRELATI__ID_FA__7D0E9093`).

### INV.EGRESO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_EGRESO` | `BIGINT` | No | PK, IDENTITY |
| `CODIGO` | `VARCHAR(24)` | No |  |
| `CLAVE_LOTE` | `UNIQUEIDENTIFIER` | Sí |  |
| `ID_MOVIMIENTO_UNICO` | `BIGINT` | Sí |  |
| `ID_TIPO_MOVIMIENTO` | `INT` | No |  |
| `ID_TERCERO` | `INT` | Sí |  |
| `FECHA` | `DATETIME2` | No |  |

Relaciones:

- `CLAVE_LOTE` → `INV.LOTE_MOVIMIENTO.CLAVE` (`FK__EGRESO__CLAVE_LO__603D47BB`).
- `ID_MOVIMIENTO_UNICO` → `INV.MOVIMIENTO.ID_MOVIMIENTO` (`FK__EGRESO__ID_MOVIM__61316BF4`).
- `ID_TERCERO` → `INV.TERCERO.ID_TERCERO` (`FK__EGRESO__ID_TERCE__6319B466`).
- `ID_TIPO_MOVIMIENTO` → `INV.TIPO_MOVIMIENTO.ID_TIPO_MOVIMIENTO` (`FK__EGRESO__ID_TIPO___6225902D`).

### INV.ESPECIFICACION_TECNICA

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_ESPECIFICACION` | `INT` | No | PK, IDENTITY |
| `NOMBRE` | `NVARCHAR(100)` | No |  |
| `TIPO_DATO` | `TINYINT` | No |  |
| `UNIDAD` | `NVARCHAR(30)` | Sí |  |

### INV.FAMILIA_ESPECIFICACION

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_FAMILIA` | `INT` | No | PK |
| `ID_ESPECIFICACION` | `INT` | No | PK |
| `OBLIGATORIO` | `BIT` | No |  |

Relaciones:

- `ID_ESPECIFICACION` → `INV.ESPECIFICACION_TECNICA.ID_ESPECIFICACION` (`FK__FAMILIA_E__ID_ES__0B5CAFEA`).
- `ID_FAMILIA` → `INV.FAMILIA_PRODUCTO.ID_FAMILIA` (`FK__FAMILIA_E__ID_FA__0A688BB1`).

### INV.FAMILIA_PRODUCTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_FAMILIA` | `INT` | No | PK, IDENTITY |
| `NOMBRE` | `NVARCHAR(100)` | No |  |
| `ID_CATEGORIA_PARAM` | `INT` | No |  |
| `ESTADO_REGISTRO` | `INT` | No |  |

Relaciones:

- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__FAMILIA_P__ESTAD__44FF419A`).
- `ID_CATEGORIA_PARAM` → `SYST.PARAMETRO_VALOR.ID_PARAMETRO_VALOR` (`FK__FAMILIA_P__ID_CA__4316F928`).

### INV.ITEM

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_ITEM` | `INT` | No | PK, IDENTITY |
| `DESCRIPCION` | `NVARCHAR(200)` | No |  |
| `MARCA` | `NVARCHAR(80)` | Sí |  |
| `MODELO` | `NVARCHAR(80)` | Sí |  |
| `ID_FAMILIA` | `INT` | No |  |
| `ESTADO_REGISTRO` | `INT` | No |  |
| `CREACION_USUARIO` | `INT` | No |  |
| `CREACION_FECHA` | `DATETIME2` | No |  |

Relaciones:

- `CREACION_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__ITEM__CREACION_U__4AB81AF0`).
- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__ITEM__ESTADO_REG__49C3F6B7`).
- `ID_FAMILIA` → `INV.FAMILIA_PRODUCTO.ID_FAMILIA` (`FK__ITEM__ID_FAMILIA__47DBAE45`).

### INV.KARDEX_MOVIMIENTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_KARDEX` | `BIGINT` | No | PK, IDENTITY |
| `ID_ACTIVO` | `INT` | No |  |
| `ID_MOVIMIENTO` | `BIGINT` | Sí |  |
| `ID_TIPO_MOVIMIENTO` | `INT` | No |  |
| `ID_UBICACION_ORIGEN` | `INT` | Sí |  |
| `ID_UBICACION_DESTINO` | `INT` | Sí |  |
| `ORIGEN_HISTORICO` | `NVARCHAR(1000)` | Sí |  |
| `DESTINO_HISTORICO` | `NVARCHAR(1000)` | Sí |  |
| `ID_USUARIO_AUTORIZA` | `INT` | Sí |  |
| `ID_USUARIO_EJECUTA` | `INT` | No |  |
| `ID_ESTADO_EVENTO` | `INT` | No |  |
| `FECHA_MOVIMIENTO` | `DATETIME2` | No |  |
| `OBSERVACIONES` | `NVARCHAR(500)` | Sí |  |

Relaciones:

- `ID_ACTIVO` → `INV.ACTIVO.ID_ACTIVO` (`FK__KARDEX_MO__ID_AC__151B244E`).
- `ID_ESTADO_EVENTO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__KARDEX_MO__ID_ES__1BC821DD`).
- `ID_MOVIMIENTO` → `INV.MOVIMIENTO.ID_MOVIMIENTO` (`FK__KARDEX_MO__ID_MO__160F4887`).
- `ID_TIPO_MOVIMIENTO` → `INV.TIPO_MOVIMIENTO.ID_TIPO_MOVIMIENTO` (`FK__KARDEX_MO__ID_TI__17036CC0`).
- `ID_UBICACION_ORIGEN` → `INV.UBICACION.ID_UBICACION` (`FK__KARDEX_MO__ID_UB__17F790F9`).
- `ID_UBICACION_DESTINO` → `INV.UBICACION.ID_UBICACION` (`FK__KARDEX_MO__ID_UB__18EBB532`).
- `ID_USUARIO_AUTORIZA` → `SEC.USUARIO.ID_USUARIO` (`FK__KARDEX_MO__ID_US__19DFD96B`).
- `ID_USUARIO_EJECUTA` → `SEC.USUARIO.ID_USUARIO` (`FK__KARDEX_MO__ID_US__1AD3FDA4`).

### INV.LOTE_MOVIMIENTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `CLAVE` | `UNIQUEIDENTIFIER` | No | PK |
| `ID_USUARIO` | `INT` | No |  |
| `HUELLA` | `CHAR(64)` | No |  |
| `FECHA` | `DATETIME2` | No |  |

Relaciones:

- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__LOTE_MOVI__ID_US__2EA5EC27`).

### INV.MANTENIMIENTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_MANTENIMIENTO` | `INT` | No | PK, IDENTITY |
| `ID_ACTIVO` | `INT` | No |  |
| `FECHA_PROGRAMADA` | `DATE` | No |  |
| `DESCRIPCION` | `NVARCHAR(500)` | No |  |
| `ID_TECNICO` | `INT` | No |  |
| `ESTADO_REGISTRO` | `INT` | No |  |

Relaciones:

- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__MANTENIMI__ESTAD__22751F6C`).
- `ID_ACTIVO` → `INV.ACTIVO.ID_ACTIVO` (`FK__MANTENIMI__ID_AC__1F98B2C1`).
- `ID_TECNICO` → `SEC.USUARIO.ID_USUARIO` (`FK__MANTENIMI__ID_TE__208CD6FA`).

### INV.MOVIMIENTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_MOVIMIENTO` | `BIGINT` | No | PK, IDENTITY |
| `ID_ACTIVO` | `INT` | No |  |
| `ID_TIPO_MOVIMIENTO` | `INT` | No |  |
| `ID_UBICACION_ORIGEN` | `INT` | Sí |  |
| `ID_UBICACION_DESTINO` | `INT` | Sí |  |
| `ID_TERCERO` | `INT` | Sí |  |
| `ID_USUARIO_SOLICITA` | `INT` | No |  |
| `ID_USUARIO_AUTORIZA` | `INT` | Sí |  |
| `ID_USUARIO_EJECUTA` | `INT` | Sí |  |
| `ID_USUARIO_RECIBE` | `INT` | Sí |  |
| `ESTADO_REGISTRO` | `INT` | No |  |
| `MOTIVO` | `NVARCHAR(500)` | No |  |
| `CLAVE_IDEMPOTENCIA` | `UNIQUEIDENTIFIER` | No |  |
| `FECHA` | `DATETIME2` | No |  |
| `VERSION` | `ROWVERSION` | No |  |
| `CLAVE_LOTE` | `UNIQUEIDENTIFIER` | Sí |  |
| `ID_EGRESO` | `BIGINT` | Sí |  |

Relaciones:

- `CLAVE_LOTE` → `INV.LOTE_MOVIMIENTO.CLAVE` (`FK__MOVIMIENT__CLAVE__65F62111`).
- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__MOVIMIENT__ESTAD__0D7A0286`).
- `ID_ACTIVO` → `INV.ACTIVO.ID_ACTIVO` (`FK__MOVIMIENT__ID_AC__03F0984C`).
- `ID_EGRESO` → `INV.EGRESO.ID_EGRESO` (`FK__MOVIMIENT__ID_EG__66EA454A`).
- `ID_TERCERO` → `INV.TERCERO.ID_TERCERO` (`FK__MOVIMIENT__ID_TE__07C12930`).
- `ID_TIPO_MOVIMIENTO` → `INV.TIPO_MOVIMIENTO.ID_TIPO_MOVIMIENTO` (`FK__MOVIMIENT__ID_TI__04E4BC85`).
- `ID_UBICACION_ORIGEN` → `INV.UBICACION.ID_UBICACION` (`FK__MOVIMIENT__ID_UB__05D8E0BE`).
- `ID_UBICACION_DESTINO` → `INV.UBICACION.ID_UBICACION` (`FK__MOVIMIENT__ID_UB__06CD04F7`).
- `ID_USUARIO_SOLICITA` → `SEC.USUARIO.ID_USUARIO` (`FK__MOVIMIENT__ID_US__08B54D69`).
- `ID_USUARIO_AUTORIZA` → `SEC.USUARIO.ID_USUARIO` (`FK__MOVIMIENT__ID_US__09A971A2`).
- `ID_USUARIO_EJECUTA` → `SEC.USUARIO.ID_USUARIO` (`FK__MOVIMIENT__ID_US__0A9D95DB`).
- `ID_USUARIO_RECIBE` → `SEC.USUARIO.ID_USUARIO` (`FK__MOVIMIENT__ID_US__0B91BA14`).

### INV.OPERACION

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_OPERACION` | `INT` | No | PK, IDENTITY |
| `ID_TIPO_MOVIMIENTO` | `INT` | No |  |
| `ID_TERCERO` | `INT` | Sí |  |
| `FECHA` | `DATE` | No |  |
| `OBSERVACIONES` | `NVARCHAR(500)` | Sí |  |
| `ID_USUARIO` | `INT` | No |  |
| `CREACION_FECHA` | `DATETIME2` | No |  |
| `ESTADO_REGISTRO` | `INT` | No |  |
| `CODIGO_INGRESO` | `VARCHAR(24)` | No |  |

Relaciones:

- `ID_TERCERO` → `INV.TERCERO.ID_TERCERO` (`FK__OPERACION__ID_TE__5441852A`).
- `ID_TIPO_MOVIMIENTO` → `INV.TIPO_MOVIMIENTO.ID_TIPO_MOVIMIENTO` (`FK__OPERACION__ID_TI__534D60F1`).
- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__OPERACION__ID_US__5535A963`).
- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK_OPERACION_ESTADO`).

### INV.OPERACION_DETALLE

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_DETALLE` | `INT` | No | PK, IDENTITY |
| `ID_OPERACION` | `INT` | No |  |
| `ID_ITEM` | `INT` | No |  |
| `CANTIDAD` | `INT` | No |  |
| `VALOR_UNITARIO` | `DECIMAL(18,2)` | Sí |  |

Relaciones:

- `ID_ITEM` → `INV.ITEM.ID_ITEM` (`FK__OPERACION__ID_IT__5AEE82B9`).
- `ID_OPERACION` → `INV.OPERACION.ID_OPERACION` (`FK__OPERACION__ID_OP__59FA5E80`).

### INV.POLITICA_DEPRECIACION

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_CATEGORIA` | `INT` | No | PK, IDENTITY |
| `NOMBRE` | `NVARCHAR(120)` | No |  |
| `CUENTA` | `VARCHAR(12)` | No |  |
| `DEPRECIABLE` | `BIT` | No |  |
| `VIDA_MESES` | `INT` | Sí |  |
| `RESIDUAL_PORCENTAJE` | `DECIMAL(5,2)` | No |  |
| `REVISION` | `INT` | No |  |
| `MOTIVO` | `NVARCHAR(300)` | No |  |

### INV.REGISTRO_LOTE

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `CLAVE` | `UNIQUEIDENTIFIER` | No | PK |
| `ID_USUARIO` | `INT` | No |  |
| `DATOS` | `XML` | No |  |
| `FECHA` | `DATETIME2` | No |  |
| `ID_OPERACION` | `INT` | Sí |  |

Relaciones:

- `ID_OPERACION` → `INV.OPERACION.ID_OPERACION` (`FK__REGISTRO___ID_OP__0697FACD`).
- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__REGISTRO___ID_US__01D345B0`).

### INV.TERCERO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_TERCERO` | `INT` | No | PK, IDENTITY |
| `DOCUMENTO` | `VARCHAR(30)` | No |  |
| `NOMBRE` | `NVARCHAR(200)` | No |  |
| `ESTADO_REGISTRO` | `INT` | No |  |
| `CONTACTO` | `NVARCHAR(150)` | Sí |  |
| `CORREO` | `NVARCHAR(150)` | Sí |  |
| `TELEFONO` | `NVARCHAR(40)` | Sí |  |
| `DIRECCION` | `NVARCHAR(250)` | Sí |  |

Relaciones:

- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__TERCERO__ESTADO___3F466844`).

### INV.TIPO_MOVIMIENTO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_TIPO_MOVIMIENTO` | `INT` | No | PK |
| `DESCRIPCION` | `NVARCHAR(100)` | No |  |
| `MODO` | `TINYINT` | No |  |
| `EFECTO_STOCK` | `SMALLINT` | No |  |
| `REQUIERE_TERCERO` | `BIT` | No |  |
| `REQUIERE_APROBACION` | `BIT` | No |  |
| `ESTADO_DESTINO` | `INT` | Sí |  |

Relaciones:

- `ESTADO_DESTINO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__TIPO_MOVI__ESTAD__5070F446`).

### INV.UBICACION

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_UBICACION` | `INT` | No | PK, IDENTITY |
| `CODIGO` | `VARCHAR(50)` | No |  |
| `NOMBRE` | `NVARCHAR(150)` | No |  |
| `ID_TIPO_ESPACIO_PARAM` | `INT` | No |  |
| `ID_UBICACION_PADRE` | `INT` | Sí |  |
| `ID_RESPONSABLE` | `INT` | Sí |  |
| `ESTADO_REGISTRO` | `INT` | No |  |
| `VERSION` | `ROWVERSION` | No |  |

Relaciones:

- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__UBICACION__ESTAD__35BCFE0A`).
- `ID_RESPONSABLE` → `SEC.USUARIO.ID_USUARIO` (`FK__UBICACION__ID_RE__33D4B598`).
- `ID_TIPO_ESPACIO_PARAM` → `SYST.PARAMETRO_VALOR.ID_PARAMETRO_VALOR` (`FK__UBICACION__ID_TI__31EC6D26`).
- `ID_UBICACION_PADRE` → `INV.UBICACION.ID_UBICACION` (`FK__UBICACION__ID_UB__32E0915F`).

### SEC.PERMISO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_PERMISO` | `INT` | No | PK |
| `MODULO` | `NVARCHAR(80)` | No |  |
| `ACCION` | `NVARCHAR(80)` | No |  |

### SEC.RECUPERACION_CLAVE

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_SOLICITUD` | `UNIQUEIDENTIFIER` | No | PK |
| `ID_USUARIO` | `INT` | No |  |
| `HASH_CODIGO` | `VARBINARY(32)` | No |  |
| `FECHA` | `DATETIME2` | No |  |
| `EXPIRA` | `DATETIME2` | No |  |
| `INTENTOS` | `INT` | No |  |
| `USADO` | `BIT` | No |  |

Relaciones:

- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__RECUPERAC__ID_US__038683F8`).

### SEC.ROL

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_ROL` | `INT` | No | PK, IDENTITY |
| `NOMBRE` | `NVARCHAR(80)` | No |  |
| `ESTADO_REGISTRO` | `INT` | No |  |

Relaciones:

- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__ROL__ESTADO_REGI__24927208`).

### SEC.ROL_PERMISO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_ROL` | `INT` | No | PK |
| `ID_PERMISO` | `INT` | No | PK |

Relaciones:

- `ID_PERMISO` → `SEC.PERMISO.ID_PERMISO` (`FK__ROL_PERMI__ID_PE__2E1BDC42`).
- `ID_ROL` → `SEC.ROL.ID_ROL` (`FK__ROL_PERMI__ID_RO__2D27B809`).

### SEC.USUARIO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_USUARIO` | `INT` | No | PK, IDENTITY |
| `USERNAME` | `NVARCHAR(80)` | No |  |
| `NOMBRE` | `NVARCHAR(150)` | No |  |
| `CORREO` | `NVARCHAR(150)` | No |  |
| `PASSWORD_HASH` | `VARCHAR(100)` | No |  |
| `ESTADO_REGISTRO` | `INT` | No |  |
| `CREACION_FECHA` | `DATETIME2` | No |  |
| `VERSION_CLAVE` | `INT` | No |  |

Relaciones:

- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__USUARIO__ESTADO___1ED998B2`).

### SEC.USUARIO_ALCANCE

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_ALCANCE` | `INT` | No | PK, IDENTITY |
| `ID_USUARIO` | `INT` | No |  |
| `ID_UBICACION` | `INT` | Sí |  |

Relaciones:

- `ID_UBICACION` → `INV.UBICACION.ID_UBICACION` (`FK__USUARIO_A__ID_UB__3A81B327`).
- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__USUARIO_A__ID_US__398D8EEE`).

### SEC.USUARIO_ROL

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_USUARIO` | `INT` | No | PK |
| `ID_ROL` | `INT` | No | PK |

Relaciones:

- `ID_ROL` → `SEC.ROL.ID_ROL` (`FK__USUARIO_R__ID_RO__2A4B4B5E`).
- `ID_USUARIO` → `SEC.USUARIO.ID_USUARIO` (`FK__USUARIO_R__ID_US__29572725`).

### SYST.ESTADO_REGISTROS

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ESTADO_REGISTRO` | `INT` | No | PK |
| `DESCRIPCION` | `NVARCHAR(100)` | No |  |
| `ABREVIATURA` | `VARCHAR(15)` | No |  |
| `TIPO_ESTADO` | `BIT` | No |  |
| `CREACION_FECHA` | `DATETIME2` | No |  |

### SYST.PARAMETRO_TIPO

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_PARAMETRO_TIPO` | `INT` | No | PK |
| `CODIGO_GRUPO` | `VARCHAR(50)` | No |  |
| `NOMBRE_GRUPO` | `NVARCHAR(100)` | No |  |

### SYST.PARAMETRO_VALOR

| Columna | Tipo | NULL | Clave / generación |
|---|---|---|---|
| `ID_PARAMETRO_VALOR` | `INT` | No | PK, IDENTITY |
| `ID_PARAMETRO_TIPO` | `INT` | No |  |
| `VALOR_CODIGO` | `VARCHAR(50)` | No |  |
| `VALOR_TEXTO` | `NVARCHAR(150)` | No |  |
| `ESTADO_REGISTRO` | `INT` | No |  |

Relaciones:

- `ESTADO_REGISTRO` → `SYST.ESTADO_REGISTROS.ESTADO_REGISTRO` (`FK__PARAMETRO__ESTAD__1920BF5C`).
- `ID_PARAMETRO_TIPO` → `SYST.PARAMETRO_TIPO.ID_PARAMETRO_TIPO` (`FK__PARAMETRO__ID_PA__173876EA`).

## Definiciones actuales de los procedimientos

Exportadas de GUI_BP después de la migración 47.

### AUD.CON_EVENTO

Operaciones locales: 1 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : AUD.CON_EVENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE AUD.CON_EVENTO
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
```

### DOC.CON_ADJUNTO

Operaciones locales: 1 = Adjuntos; 2 = Adjunto Leer.

```sql
/*
    PROCEDIMIENTO : DOC.CON_ADJUNTO
    PROPÓSITO     : CONSULTAS AUTORIZADAS DEL MÓDULO
    TIPOS         : 1, 2
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    Implementación de DOC.sp_Adjuntos; conserva validación, alcance y transacción.
    Implementación de DOC.sp_AdjuntoLeer; conserva validación, alcance y transacción.
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [DOC].[CON_ADJUNTO]
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL,
    @LIDOCUME      INT=NULL,
    @LIACTIVO      INT=NULL,
    @LGIDREGI      UNIQUEIDENTIFIER=NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- TIPO 1: ADJUNTOS
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF (@LIDOCUME IS NOT NULL
                    AND DOC.fnPuedeDocumento(@LIUSUARI, @LIDOCUME) = 0)
                   OR (@LIACTIVO IS NOT NULL
                       AND (SEC.fnTienePermiso(@LIUSUARI, 701) = 0
                            OR SEC.fnPuedeActivo(@LIUSUARI, @LIACTIVO) = 0))
                    THROW 51003, N'Recurso fuera de alcance.', 1;
                SELECT ID_ADJUNTO AS id,
                       NOMBRE AS name,
                       MIME AS mime,
                       TAMANO AS size
                FROM   DOC.ADJUNTO
                WHERE  (@LIDOCUME IS NOT NULL
                        AND ID_DOCUMENTO = @LIDOCUME)
                       OR (@LIACTIVO IS NOT NULL
                           AND ID_ACTIVO = @LIACTIVO);
                RETURN;
            END
        -- TIPO 2: ADJUNTO LEER
        IF @LITIPSQL = 2
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                DECLARE @LIDOCU01 AS INT, @LIACTI01 AS INT;
                SELECT @LIDOCU01 = ID_DOCUMENTO,
                       @LIACTI01 = ID_ACTIVO
                FROM   DOC.ADJUNTO
                WHERE  ID_ADJUNTO = @LGIDREGI;
                IF SEC.fnTienePermiso(@LIUSUARI, 701) = 0
                   OR (@LIDOCU01 IS NOT NULL
                       AND DOC.fnPuedeDocumento(@LIUSUARI, @LIDOCU01) = 0)
                   OR (@LIACTI01 IS NOT NULL
                       AND SEC.fnPuedeActivo(@LIUSUARI, @LIACTI01) = 0)
                    THROW 51003, N'Recurso fuera de alcance.', 1;
                SELECT a.NOMBRE AS name,
                       a.MIME AS mime,
                       b.CONTENIDO AS content
                FROM   DOC.ADJUNTO AS a
                       INNER JOIN
                       GUI_BF.dbo.ADJUNTO_BINARIO AS b
                       ON b.ID_ADJUNTO = a.ID_ADJUNTO
                WHERE  a.ID_ADJUNTO = @LGIDREGI;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
```

### DOC.CON_DOCUMENTO

Operaciones locales: 1 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : DOC.CON_DOCUMENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE DOC.CON_DOCUMENTO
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
```

### DOC.CON_FOTO

Operaciones locales: 1 = Producto Fotos; 2 = Producto Foto Leer.

```sql
/*
    PROCEDIMIENTO : DOC.CON_FOTO
    PROPÓSITO     : CONSULTAS AUTORIZADAS DEL MÓDULO
    TIPOS         : 1, 2
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    Implementación de DOC.sp_ProductoFotos; conserva validación, alcance y transacción.
    Implementación de DOC.sp_ProductoFotoLeer; conserva validación, alcance y transacción.
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [DOC].[CON_FOTO]
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL,
    @LIPRODUC      INT=NULL,
    @LGIDREGI      UNIQUEIDENTIFIER=NULL,
    @LBESMINI      BIT=NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- TIPO 1: PRODUCTO FOTOS
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF DOC.fnPuedeProductoFoto(@LIUSUARI, @LIPRODUC) = 0
                    THROW 51003, N'Producto fuera de alcance.', 1;
                SELECT   ID_FOTO AS id,
                         NOMBRE AS name,
                         TAMANO AS size,
                         TAMANO_MINIATURA AS thumbnailSize,
                         ANCHO AS width,
                         ALTO AS height,
                         PRINCIPAL AS isCover
                FROM     DOC.FOTO_PRODUCTO
                WHERE    ID_ITEM = @LIPRODUC
                         AND ESTADO_REGISTRO = 1
                ORDER BY PRINCIPAL DESC, FECHA, ID_FOTO;
                RETURN;
            END
        -- TIPO 2: PRODUCTO FOTO LEER
        IF @LITIPSQL = 2
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                DECLARE @LIPROD01 AS INT;
                SELECT @LIPROD01 = ID_ITEM
                FROM   DOC.FOTO_PRODUCTO
                WHERE  ID_FOTO = @LGIDREGI
                       AND ESTADO_REGISTRO = 1;
                IF @LIPROD01 IS NULL
                    THROW 51004, N'Foto inexistente.', 1;
                IF DOC.fnPuedeProductoFoto(@LIUSUARI, @LIPROD01) = 0
                    THROW 51003, N'Producto fuera de alcance.', 1;
                SELECT CASE WHEN @LBESMINI = 1 THEN b.MINIATURA ELSE b.CONTENIDO END AS content
                FROM   GUI_BF.dbo.FOTO_PRODUCTO_BINARIO AS b
                WHERE  b.ID_FOTO = @LGIDREGI;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
```

### DOC.SQL_ADJUNTO

Operaciones locales: 1 = Adjunto Guardar.

```sql
/*
    PROCEDIMIENTO : DOC.SQL_ADJUNTO
    PROPÓSITO     : OPERACIONES AUTORIZADAS DEL MÓDULO
    TIPOS         : 1
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    El SP interno administra la transacción; no se agrega un segundo COMMIT.
    Implementación de DOC.sp_AdjuntoGuardar; conserva validación, alcance y transacción.
    Transacción local entre bases en la MISMA instancia. No requiere transacción distribuida.
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [DOC].[SQL_ADJUNTO]
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL,
    @LGIDREGI      UNIQUEIDENTIFIER=NULL,
    @LIDOCUME      INT=NULL,
    @LIACTIVO      INT=NULL,
    @LSNOMBRE      NVARCHAR(255)=NULL,
    @LSTIPMIM      VARCHAR(80)=NULL,
    @LITAMANO      INT=NULL,
    @LSSHA256      CHAR(64)=NULL,
    @LVCONTEN      VARBINARY(MAX)=NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- TIPO 1: ADJUNTO GUARDAR
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 702) = 0
                    THROW 51003, N'Permiso insuficiente.', 1;
                IF (@LIDOCUME IS NOT NULL
                    AND DOC.fnPuedeDocumento(@LIUSUARI, @LIDOCUME) = 0)
                   OR (@LIACTIVO IS NOT NULL
                       AND SEC.fnPuedeActivo(@LIUSUARI, @LIACTIVO) = 0)
                    THROW 51003, N'Recurso fuera de alcance.', 1;
                IF DATALENGTH(@LVCONTEN) <> @LITAMANO
                    THROW 51002, N'Tamaño de archivo inválido.', 1;
                BEGIN TRY
                    BEGIN TRANSACTION;
                    INSERT  GUI_BF.dbo.ADJUNTO_BINARIO (ID_ADJUNTO, CONTENIDO)
                    VALUES                            (@LGIDREGI, @LVCONTEN);
                    INSERT  DOC.ADJUNTO (ID_ADJUNTO, ID_DOCUMENTO, ID_ACTIVO, NOMBRE, MIME, TAMANO, SHA256, ID_USUARIO)
                    VALUES             (@LGIDREGI, @LIDOCUME, @LIACTIVO, @LSNOMBRE, @LSTIPMIM, @LITAMANO, @LSSHA256, @LIUSUARI);
                    INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO, DETALLE)
                    VALUES            (@LIUSUARI, 70, 702, COALESCE (@LIDOCUME, @LIACTIVO), N'Adjunto registrado');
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
```

### DOC.SQL_DOCUMENTO

Operaciones locales: 1 = Registrar documento.

```sql
/*
 PROCEDIMIENTO : DOC.SQL_DOCUMENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE DOC.SQL_DOCUMENTO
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
```

### DOC.SQL_FOTO

Operaciones locales: 1 = Producto Foto Guardar; 2 = Producto Foto Cambiar.

```sql
/*
    PROCEDIMIENTO : DOC.SQL_FOTO
    PROPÓSITO     : OPERACIONES AUTORIZADAS DEL MÓDULO
    TIPOS         : 1, 2
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    El SP interno administra la transacción; no se agrega un segundo COMMIT.
    Implementación de DOC.sp_ProductoFotoGuardar; conserva validación, alcance y transacción.
    Una fila por producto serializa cupo, portada y deduplicación.
    Implementación de DOC.sp_ProductoFotoCambiar; conserva validación, alcance y transacción.
    Baja lógica: mantiene el binario y el registro en sus mismas tablas.
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [DOC].[SQL_FOTO]
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL,
    @LIPRODUC      INT=NULL,
    @LGIDREGI      UNIQUEIDENTIFIER=NULL,
    @LSNOMBRE      NVARCHAR(200)=NULL,
    @LSSHA         CHAR(64)=NULL,
    @LIANCHO       INT=NULL,
    @LIALTO        INT=NULL,
    @LVCONTEN      VARBINARY(MAX)=NULL,
    @LVMINIAT      VARBINARY(MAX)=NULL,
    @LSACCION      VARCHAR(10)=NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- TIPO 1: PRODUCTO FOTO GUARDAR
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                IF SEC.fnEsAdministrador(@LIUSUARI) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 303) = 0
                   OR DOC.fnPuedeProductoFoto(@LIUSUARI, @LIPRODUC) = 0
                    THROW 51003, N'Solo un administrador puede cambiar las fotos.', 1;
                BEGIN TRANSACTION;
                BEGIN TRY
                    DECLARE @LIPROBE AS INT, @LGEXISTE AS UNIQUEIDENTIFIER, @LBPRINCI AS BIT = 0;
                    SELECT @LIPROBE = ID_ITEM
                    FROM   INV.ITEM WITH (UPDLOCK, HOLDLOCK)
                    WHERE  ID_ITEM = @LIPRODUC;
                    SELECT @LGEXISTE = ID_FOTO
                    FROM   DOC.FOTO_PRODUCTO
                    WHERE  ID_ITEM = @LIPRODUC
                           AND SHA256 = @LSSHA
                           AND ESTADO_REGISTRO = 1;
                    IF @LGEXISTE IS NOT NULL
                        BEGIN
                            COMMIT TRANSACTION;
                            SELECT @LGEXISTE AS id;
                            RETURN;
                        END
                    IF (SELECT COUNT(*)
                        FROM   DOC.FOTO_PRODUCTO
                        WHERE  ID_ITEM = @LIPRODUC
                               AND ESTADO_REGISTRO = 1) >= 5
                        THROW 51009, N'Cada producto admite hasta cinco fotos.', 1;
                    IF NOT EXISTS (SELECT 1
                                   FROM   DOC.FOTO_PRODUCTO
                                   WHERE  ID_ITEM = @LIPRODUC
                                          AND ESTADO_REGISTRO = 1)
                        SET @LBPRINCI = 1;
                    INSERT  GUI_BF.dbo.FOTO_PRODUCTO_BINARIO (ID_FOTO, CONTENIDO, MINIATURA)
                    VALUES                                  (@LGIDREGI, @LVCONTEN, @LVMINIAT);
                    INSERT  DOC.FOTO_PRODUCTO (ID_FOTO, ID_ITEM, ID_USUARIO, NOMBRE, SHA256, TAMANO, TAMANO_MINIATURA, ANCHO, ALTO, PRINCIPAL)
                    VALUES                   (@LGIDREGI, @LIPRODUC, @LIUSUARI, @LSNOMBRE, @LSSHA, DATALENGTH(@LVCONTEN), DATALENGTH(@LVMINIAT), @LIANCHO, @LIALTO, @LBPRINCI);
                    INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO, DETALLE)
                    VALUES            (@LIUSUARI, 30, 303, @LIPRODUC, N'Foto de producto añadida: ' + CONVERT (NVARCHAR (36), @LGIDREGI));
                    COMMIT TRANSACTION;
                    SELECT @LGIDREGI AS id;
                END TRY
                BEGIN CATCH
                    IF @@TRANCOUNT > 0
                        ROLLBACK;
                    THROW;
                END CATCH
                RETURN;
            END
        -- TIPO 2: PRODUCTO FOTO CAMBIAR
        IF @LITIPSQL = 2
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                IF SEC.fnEsAdministrador(@LIUSUARI) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 303) = 0
                   OR DOC.fnPuedeProductoFoto(@LIUSUARI, @LIPRODUC) = 0
                    THROW 51003, N'Solo un administrador puede cambiar las fotos.', 1;
                IF @LSACCION NOT IN ('cover', 'remove')
                    THROW 51002, N'Acción de foto inválida.', 1;
                BEGIN TRANSACTION;
                BEGIN TRY
                    DECLARE @LIPROB01 AS INT, @LBPRIN01 AS BIT, @LGSIGUIE AS UNIQUEIDENTIFIER;
                    SELECT @LIPROB01 = ID_ITEM
                    FROM   INV.ITEM WITH (UPDLOCK, HOLDLOCK)
                    WHERE  ID_ITEM = @LIPRODUC;
                    SELECT @LBPRIN01 = PRINCIPAL
                    FROM   DOC.FOTO_PRODUCTO WITH (UPDLOCK, HOLDLOCK)
                    WHERE  ID_FOTO = @LGIDREGI
                           AND ID_ITEM = @LIPRODUC
                           AND ESTADO_REGISTRO = 1;
                    IF @LBPRIN01 IS NULL
                        THROW 51004, N'Foto inexistente.', 1;
                    IF @LSACCION = 'cover'
                        BEGIN
                            UPDATE  DOC.FOTO_PRODUCTO
                                SET PRINCIPAL = 0
                            WHERE   ID_ITEM = @LIPRODUC
                                    AND ESTADO_REGISTRO = 1
                                    AND PRINCIPAL = 1;
                            UPDATE  DOC.FOTO_PRODUCTO
                                SET PRINCIPAL = 1
                            WHERE   ID_FOTO = @LGIDREGI;
                        END
                    ELSE
                        BEGIN
                            UPDATE  DOC.FOTO_PRODUCTO
                                SET ESTADO_REGISTRO = 2,
                                    PRINCIPAL       = 0
                            WHERE   ID_FOTO = @LGIDREGI;
                            IF @LBPRIN01 = 1
                                BEGIN
                                    SELECT   TOP (1) @LGSIGUIE = ID_FOTO
                                    FROM     DOC.FOTO_PRODUCTO
                                    WHERE    ID_ITEM = @LIPRODUC
                                             AND ESTADO_REGISTRO = 1
                                    ORDER BY FECHA, ID_FOTO;
                                    UPDATE  DOC.FOTO_PRODUCTO
                                        SET PRINCIPAL = 1
                                    WHERE   ID_FOTO = @LGSIGUIE;
                                END
                        END
                    INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO, DETALLE)
                    VALUES            (@LIUSUARI, 30, 303, @LIPRODUC, N'Foto ' + CONVERT (NVARCHAR (10), @LSACCION) + N': ' + CONVERT (NVARCHAR (36), @LGIDREGI));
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
```

### INV.CON_ACTIVO

Operaciones locales: 1 = Activo Por QR; 2 = Kardex_Obtener Historial Producto; 3 = Especificaciones; 4 = Activo Buscar; 5 = Activo Edicion Obtener; 6 = Activo Edicion Campos; 7 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : INV.CON_ACTIVO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE [INV].[CON_ACTIVO]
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
```

### INV.CON_CATALOGO

```sql
/*
    PROCEDIMIENTO : INV.CON_CATALOGO
    PROPÓSITO     : CONSULTAS AUTORIZADAS DEL MÓDULO
    TIPOS         : 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    Implementación de INV.sp_Lookup; conserva validación, alcance y transacción.
    GUI_TIPOS_SOLICITABLES
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [INV].[CON_CATALOGO]
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        IF @LITIPSQL IN (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13)
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF NOT EXISTS (SELECT 1
                               FROM   SEC.USUARIO
                               WHERE  ID_USUARIO = @LIUSUARI
                                      AND ESTADO_REGISTRO = 1)
                    THROW 51003, N'Cuenta inactiva.', 1;
                -- TIPO 1: OPERACIÓN 1
                IF @LITIPSQL = 1
                    SELECT ID_PARAMETRO_VALOR AS id,
                           VALOR_TEXTO AS name,
                           ID_PARAMETRO_TIPO AS groupId
                    FROM   SYST.PARAMETRO_VALOR
                    WHERE  ESTADO_REGISTRO = 1;
                -- TIPO 2: OPERACIÓN 2
                IF @LITIPSQL = 2
                    SELECT ID_FAMILIA AS id,
                           NOMBRE AS name,
                           ID_CATEGORIA_PARAM AS categoryId
                    FROM   INV.FAMILIA_PRODUCTO
                    WHERE  ESTADO_REGISTRO = 1;
                -- TIPO 3: OPERACIÓN 3
                IF @LITIPSQL = 3
                    SELECT ID_UBICACION AS id,
                           NOMBRE AS name,
                           ID_UBICACION_PADRE AS parentId
                    FROM   INV.UBICACION
                    WHERE  ID_UBICACION IN (SELECT ID_UBICACION
                                            FROM   SEC.fnUbicaciones(@LIUSUARI))
                           AND ESTADO_REGISTRO = 1;
                -- TIPO 4: OPERACIÓN 4
                IF @LITIPSQL = 4
                    SELECT ID_USUARIO AS id,
                           NOMBRE AS name
                    FROM   SEC.USUARIO
                    WHERE  ESTADO_REGISTRO = 1;
                -- TIPO 5: OPERACIÓN 5
                IF @LITIPSQL = 5
                   AND (SEC.fnTienePermiso(@LIUSUARI, 701) = 1
                        OR SEC.fnTienePermiso(@LIUSUARI, 402) = 1
                        OR SEC.fnTienePermiso(@LIUSUARI, 1301) = 1
                        OR SEC.fnTienePermiso(@LIUSUARI, 1402) = 1)
                    SELECT ID_TERCERO AS id,
                           NOMBRE AS name,
                           DOCUMENTO AS document
                    FROM   INV.TERCERO
                    WHERE  ESTADO_REGISTRO = 1;
                -- TIPO 6: OPERACIÓN 6
                IF @LITIPSQL = 6
                    SELECT ID_ITEM AS id,
                           DESCRIPCION AS name,
                           ID_FAMILIA AS familyId,
                           MARCA AS brand,
                           MODELO AS model
                    FROM   INV.ITEM
                    WHERE  ESTADO_REGISTRO = 1;
                -- TIPO 7: OPERACIÓN 7
                IF @LITIPSQL = 7
                    SELECT ID_TIPO_MOVIMIENTO AS id,
                           DESCRIPCION AS name,
                           MODO AS mode,
                           REQUIERE_TERCERO AS institutionRequired
                    FROM   INV.TIPO_MOVIMIENTO
                    WHERE  ID_TIPO_MOVIMIENTO NOT IN (8, 9);
                -- TIPO 8: OPERACIÓN 8
                IF @LITIPSQL = 8
                    SELECT CAST (NULL AS INT) AS id
                    WHERE  1 = 0;
                -- TIPO 9: OPERACIÓN 9
                IF @LITIPSQL = 9
                    SELECT ID_ESPECIFICACION AS id,
                           NOMBRE AS name,
                           TIPO_DATO AS dataType,
                           UNIDAD AS unit
                    FROM   INV.ESPECIFICACION_TECNICA;
                -- TIPO 10: OPERACIÓN 10
                IF @LITIPSQL = 10
                    SELECT ID_CATEGORIA AS categoryId,
                           ID_ESPECIFICACION AS specificationId,
                           OBLIGATORIO AS required
                    FROM   INV.CATEGORIA_ESPECIFICACION;
                -- TIPO 11: OPERACIÓN 11
                IF @LITIPSQL = 11
                   AND SEC.fnTienePermiso(@LIUSUARI, 1001) = 1
                    SELECT ID_PERMISO AS id,
                           MODULO AS module,
                           ACCION AS name
                    FROM   SEC.PERMISO;
                -- TIPO 12: OPERACIÓN 12
                IF @LITIPSQL = 12
                   AND SEC.fnTienePermiso(@LIUSUARI, 901) = 1
                    SELECT ID_ROL AS id,
                           NOMBRE AS name
                    FROM   SEC.ROL
                    WHERE  ESTADO_REGISTRO = 1;
                -- TIPO 13: OPERACIÓN 13
                IF @LITIPSQL = 13
                    SELECT ID_FAMILIA AS familyId,
                           ID_ESPECIFICACION AS specificationId,
                           OBLIGATORIO AS required
                    FROM   INV.FAMILIA_ESPECIFICACION;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
```

### INV.CON_CONFIGURACION

Operaciones locales: 1 = Configuracion Grupos; 2 = Configuracion Listar; 3 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : INV.CON_CONFIGURACION
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE [INV].[CON_CONFIGURACION]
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
```

### INV.CON_DEPRECIACION

Operaciones locales: 1 = Politicas Depreciacion; 2 = Valoracion Obtener.

```sql
/*
    PROCEDIMIENTO : INV.CON_DEPRECIACION
    PROPÓSITO     : CONSULTAS AUTORIZADAS DEL MÓDULO
    TIPOS         : 1, 2
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    Implementación de INV.sp_PoliticasDepreciacion; conserva validación, alcance y transacción.
    Implementación de INV.sp_ValoracionObtener; conserva validación, alcance y transacción.
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [INV].[CON_DEPRECIACION]
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL,
    @LIACTIVO      INT=NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- TIPO 1: POLITICAS DEPRECIACION
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                   AND SEC.fnTienePermiso(@LIUSUARI, 1101) = 0
                    THROW 51003, N'Permiso insuficiente.', 1;
                SELECT   ID_CATEGORIA AS categoryId,
                         NOMBRE AS name,
                         CUENTA AS accountCode,
                         DEPRECIABLE AS depreciable,
                         VIDA_MESES AS usefulLifeMonths,
                         RESIDUAL_PORCENTAJE AS residualPercent,
                         REVISION AS expectedVersion,
                         MOTIVO AS reason,
                         CASE WHEN DEPRECIABLE = 1 THEN CAST (1200.0 / VIDA_MESES AS DECIMAL (10, 4)) ELSE 0 END AS annualRate
                FROM     INV.POLITICA_DEPRECIACION
                ORDER BY CUENTA;
                RETURN;
            END
        -- TIPO 2: VALORACION OBTENER
        IF @LITIPSQL = 2
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                   OR SEC.fnPuedeActivo(@LIUSUARI, @LIACTIVO) = 0
                    THROW 51003, N'Activo inexistente o fuera de su alcance.', 1;
                SELECT v.ID_CATEGORIA AS accountingCategoryId,
                       v.CATEGORIA AS accountingCategory,
                       v.CUENTA AS accountCode,
                       v.REVISION AS policyVersion,
                       v.PRECIO AS unitPrice,
                       v.RESIDUAL AS residualValue,
                       v.DEPRECIABLE AS depreciable,
                       v.VIDA_MESES AS usefulLifeMonths,
                       v.FECHA_USO AS availableForUseDate,
                       'PEN' AS currency,
                       (SELECT COALESCE (a.FECHA_ADQUISICION, o.FECHA)
                        FROM   INV.ACTIVO AS a
                               INNER JOIN
                               INV.OPERACION_DETALLE AS d
                               ON d.ID_DETALLE = a.ID_DETALLE_INGRESO
                               INNER JOIN
                               INV.OPERACION AS o
                               ON o.ID_OPERACION = d.ID_OPERACION
                        WHERE  a.ID_ACTIVO = v.ID_ACTIVO) AS acquisitionDate,
                       (SELECT MIN(CONVERT (DATE, e.FECHA))
                        FROM   INV.MOVIMIENTO AS m
                               INNER JOIN
                               INV.EGRESO AS e
                               ON e.ID_EGRESO = m.ID_EGRESO
                        WHERE  m.ID_ACTIVO = v.ID_ACTIVO) AS disposalDate
                FROM   INV.ACTIVO_VALORACION AS v
                WHERE  v.ID_ACTIVO = @LIACTIVO
                       AND SEC.fnTienePermiso(@LIUSUARI, 301) = 1
                       AND SEC.fnPuedeActivo(@LIUSUARI, v.ID_ACTIVO) = 1;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
```

### INV.CON_EGRESO

```sql
/*
    PROCEDIMIENTO : INV.CON_EGRESO
    PROPÓSITO     : CONSULTAS AUTORIZADAS DEL MÓDULO
    TIPOS         : 1, 2, 3
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    Implementación de INV.sp_Egresos; conserva validación, alcance y transacción.
    Una cabecera solo es visible si todas sus unidades están dentro del alcance.
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [INV].[CON_EGRESO]
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL,
    @LIIDREGI      BIGINT=NULL,
    @LIOFFSET      INT=0,
    @LITOMAR       INT=11
)
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2, 3)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        IF @LITIPSQL IN (1, 2, 3)
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 1501) = 0
                    THROW 51003, N'Permiso insuficiente.', 1;
                IF @LIOFFSET < 0
                   OR @LITOMAR < 1
                   OR @LITOMAR > 101
                    THROW 51002, N'Paginación inválida.', 1;
                DECLARE @LTVISIBL TABLE (
                    ID BIGINT PRIMARY KEY);
                INSERT @LTVISIBL
                SELECT e.ID_EGRESO
                FROM   INV.EGRESO AS e
                WHERE  EXISTS (SELECT 1
                               FROM   INV.MOVIMIENTO AS m
                               WHERE  m.ID_EGRESO = e.ID_EGRESO
                                      AND m.ESTADO_REGISTRO = 203)
                       AND NOT EXISTS (SELECT 1
                                       FROM   INV.MOVIMIENTO AS m
                                       WHERE  m.ID_EGRESO = e.ID_EGRESO
                                              AND SEC.fnPuedeMovimientoEgreso(@LIUSUARI, m.ID_MOVIMIENTO) = 0);
                -- TIPO 1: OPERACIÓN 1
                IF @LITIPSQL = 1
                    BEGIN
                        SELECT   e.ID_EGRESO AS id,
                                 e.CODIGO AS code,
                                 CONVERT (VARCHAR (10), e.FECHA, 23) AS date,
                                 t.DESCRIPCION AS type,
                                 COALESCE (p.NOMBRE, (SELECT   TOP (1) m.MOTIVO
                                                      FROM     INV.MOVIMIENTO AS m
                                                      WHERE    m.ID_EGRESO = e.ID_EGRESO
                                                      ORDER BY m.ID_MOVIMIENTO), N'Baja definitiva') AS institution,
                                 (SELECT COUNT(*)
                                  FROM   INV.MOVIMIENTO AS m
                                  WHERE  m.ID_EGRESO = e.ID_EGRESO
                                         AND m.ESTADO_REGISTRO = 203) AS quantity,
                                 (SELECT COUNT(*)
                                  FROM   (SELECT d.ID_DOCUMENTO
                                          FROM   DOC.EGRESO_DOCUMENTO AS d
                                          WHERE  d.ID_EGRESO = e.ID_EGRESO
                                          UNION
                                          SELECT d.ID_DOCUMENTO
                                          FROM   DOC.MOVIMIENTO_DOCUMENTO AS d
                                                 INNER JOIN
                                                 INV.MOVIMIENTO AS m
                                                 ON m.ID_MOVIMIENTO = d.ID_MOVIMIENTO
                                          WHERE  m.ID_EGRESO = e.ID_EGRESO) AS x) AS documents,
                                 e.ID_TIPO_MOVIMIENTO AS typeId,
                                 CASE WHEN e.CLAVE_LOTE IS NOT NULL
                                           AND EXISTS (SELECT 1
                                                       FROM   INV.MOVIMIENTO AS m
                                                       WHERE  m.CLAVE_LOTE = e.CLAVE_LOTE
                                                              AND m.ESTADO_REGISTRO <> 203) THEN N'Confirmación parcial' ELSE N'Confirmado' END AS status
                        FROM     INV.EGRESO AS e
                                 INNER JOIN
                                 @LTVISIBL AS v
                                 ON v.ID = e.ID_EGRESO
                                 INNER JOIN
                                 INV.TIPO_MOVIMIENTO AS t
                                 ON t.ID_TIPO_MOVIMIENTO = e.ID_TIPO_MOVIMIENTO
                                 LEFT OUTER JOIN
                                 INV.TERCERO AS p
                                 ON p.ID_TERCERO = e.ID_TERCERO
                        ORDER BY e.ID_EGRESO DESC
                        OFFSET @LIOFFSET ROWS FETCH NEXT @LITOMAR ROWS ONLY;
                        RETURN;
                    END
                IF NOT EXISTS (SELECT 1
                               FROM   @LTVISIBL
                               WHERE  ID = @LIIDREGI)
                    THROW 51003, N'Egreso inexistente o fuera de alcance.', 1;
                -- TIPO 2: OPERACIÓN 2
                IF @LITIPSQL = 2
                    SELECT   m.ID_ACTIVO AS id,
                             m.ID_MOVIMIENTO AS movementId,
                             a.CODIGO_PATRIMONIAL AS code,
                             COALESCE (a.NOMBRE_PRODUCTO, i.DESCRIPCION) AS name,
                             a.NUMERO_SERIE AS serial,
                             k.ORIGEN_HISTORICO AS origin,
                             m.MOTIVO AS reason,
                             CONVERT (VARCHAR (23), k.FECHA_MOVIMIENTO, 126) + 'Z' AS date,
                             u.NOMBRE AS authorizedBy,
                             x.NOMBRE AS confirmedBy,
                             s.DESCRIPCION AS status
                    FROM     INV.MOVIMIENTO AS m
                             INNER JOIN
                             INV.ACTIVO AS a
                             ON a.ID_ACTIVO = m.ID_ACTIVO
                             INNER JOIN
                             INV.ITEM AS i
                             ON i.ID_ITEM = a.ID_ITEM
                             INNER JOIN
                             INV.KARDEX_MOVIMIENTO AS k
                             ON k.ID_MOVIMIENTO = m.ID_MOVIMIENTO
                                AND k.ID_ESTADO_EVENTO = 203
                             INNER JOIN
                             SYST.ESTADO_REGISTROS AS s
                             ON s.ESTADO_REGISTRO = a.ESTADO_REGISTRO
                             LEFT OUTER JOIN
                             SEC.USUARIO AS u
                             ON u.ID_USUARIO = m.ID_USUARIO_AUTORIZA
                             LEFT OUTER JOIN
                             SEC.USUARIO AS x
                             ON x.ID_USUARIO = m.ID_USUARIO_RECIBE
                    WHERE    m.ID_EGRESO = @LIIDREGI
                             AND m.ESTADO_REGISTRO = 203
                    ORDER BY a.ID_ACTIVO;
                ELSE
                    -- TIPO 3: OPERACIÓN 3
                    IF @LITIPSQL = 3
                        SELECT   d.ID_DOCUMENTO AS id,
                                 d.NUMERO AS number,
                                 p.VALOR_TEXTO AS type,
                                 d.FECHA AS date
                        FROM     DOC.DOCUMENTO AS d
                                 INNER JOIN
                                 SYST.PARAMETRO_VALOR AS p
                                 ON p.ID_PARAMETRO_VALOR = d.ID_TIPO_DOCUMENTO
                        WHERE    d.ID_DOCUMENTO IN (SELECT ID_DOCUMENTO
                                                    FROM   DOC.EGRESO_DOCUMENTO
                                                    WHERE  ID_EGRESO = @LIIDREGI
                                                    UNION
                                                    SELECT md.ID_DOCUMENTO
                                                    FROM   DOC.MOVIMIENTO_DOCUMENTO AS md
                                                           INNER JOIN
                                                           INV.MOVIMIENTO AS m
                                                           ON m.ID_MOVIMIENTO = md.ID_MOVIMIENTO
                                                    WHERE  m.ID_EGRESO = @LIIDREGI)
                        ORDER BY d.ID_DOCUMENTO;
                    ELSE
                        THROW 51002, N'Vista de egreso inválida.', 1;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
```

### INV.CON_INGRESO

Operaciones locales: 4 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : INV.CON_INGRESO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE [INV].[CON_INGRESO]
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
```

### INV.CON_LISTADO

```sql
/*
 PROCEDIMIENTO : INV.CON_LISTADO
 PROPÓSITO : ADAPTADOR PARA LLAMADORES ANTERIORES
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.CON_LISTADO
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
```

### INV.CON_MANTENIMIENTO

Operaciones locales: 1 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : INV.CON_MANTENIMIENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.CON_MANTENIMIENTO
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
```

### INV.CON_MOVIMIENTO

Operaciones locales: 1 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : INV.CON_MOVIMIENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.CON_MOVIMIENTO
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
```

### INV.CON_PROVEEDOR

Operaciones locales: 1 = Proveedor Por Documento; 2 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : INV.CON_PROVEEDOR
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE [INV].[CON_PROVEEDOR]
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
```

### INV.CON_REPORTE

Operaciones locales: 1 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : INV.CON_REPORTE
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.CON_REPORTE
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
```

### INV.CON_RESUMEN

Operaciones locales: 3 = Indicadores del resumen.

```sql
/*
 PROCEDIMIENTO : INV.CON_RESUMEN
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE [INV].[CON_RESUMEN]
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
```

### INV.CON_SERVICIO

```sql
/*
    PROCEDIMIENTO : INV.CON_SERVICIO
    PROPÓSITO     : CONSULTAS AUTORIZADAS DEL MÓDULO
    TIPOS         : 1, 2, 3, 4
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    Implementación de INV.sp_ContextoServicio; conserva validación, alcance y transacción.
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [INV].[CON_SERVICIO]
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL,
    @LIIDREGI      BIGINT=NULL,
    @LGCLAVE       UNIQUEIDENTIFIER=NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2, 3, 4)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        IF @LITIPSQL IN (1, 2, 3, 4)
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                -- TIPO 1: OPERACIÓN 1
                IF @LITIPSQL = 1
                    BEGIN
                        IF SEC.fnTienePermiso(@LIUSUARI, 302) = 0
                            THROW 51003, N'No puede registrar activos.', 1;
                        SELECT d.ID_DETALLE AS id,
                               d.CANTIDAD AS quantity,
                               (SELECT COUNT(*)
                                FROM   INV.ACTIVO AS a
                                WHERE  a.ID_DETALLE_INGRESO = d.ID_DETALLE) AS registered
                        FROM   INV.OPERACION_DETALLE AS d
                               INNER JOIN
                               INV.OPERACION AS o
                               ON o.ID_OPERACION = d.ID_OPERACION
                        WHERE  d.ID_DETALLE = @LIIDREGI
                               AND (o.ID_USUARIO = @LIUSUARI
                                    OR EXISTS (SELECT 1
                                               FROM   SEC.USUARIO_ALCANCE
                                               WHERE  ID_USUARIO = @LIUSUARI
                                                      AND ID_UBICACION IS NULL));
                        IF @@ROWCOUNT = 0
                            THROW 51003, N'Detalle de ingreso inexistente o fuera de alcance.', 1;
                    END
                ELSE
                    -- TIPO 2: OPERACIÓN 2
                    IF @LITIPSQL = 2
                        BEGIN
                            IF SEC.fnTienePermiso(@LIUSUARI, 402) = 0
                               OR SEC.fnPuedeActivo(@LIUSUARI, TRY_CAST (@LIIDREGI AS INT)) = 0
                                THROW 51003, N'Activo fuera de alcance.', 1;
                            SELECT ID_ACTIVO AS id,
                                   ESTADO_REGISTRO AS stateId,
                                   ID_UBICACION_ACTUAL AS locationId
                            FROM   INV.ACTIVO
                            WHERE  ID_ACTIVO = @LIIDREGI;
                        END
                    ELSE
                        -- TIPO 3: OPERACIÓN 3
                        IF @LITIPSQL = 3
                            BEGIN
                                IF SEC.fnTienePermiso(@LIUSUARI, 403) = 0
                                   AND SEC.fnTienePermiso(@LIUSUARI, 404) = 0
                                   AND SEC.fnTienePermiso(@LIUSUARI, 405) = 0
                                    THROW 51003, N'No puede avanzar movimientos.', 1;
                                SELECT m.ESTADO_REGISTRO AS stateId
                                FROM   INV.MOVIMIENTO AS m
                                WHERE  m.ID_MOVIMIENTO = @LIIDREGI
                                       AND SEC.fnPuedeActivo(@LIUSUARI, m.ID_ACTIVO) = 1;
                                IF @@ROWCOUNT = 0
                                    THROW 51003, N'Movimiento inexistente o fuera de alcance.', 1;
                            END
                        ELSE
                            -- TIPO 4: OPERACIÓN 4
                            IF @LITIPSQL = 4
                                BEGIN
                                    IF SEC.fnTienePermiso(@LIUSUARI, 402) = 0
                                        THROW 51003, N'No puede solicitar movimientos.', 1;
                                    SELECT ID_MOVIMIENTO AS id,
                                           ID_ACTIVO AS assetId,
                                           ID_TIPO_MOVIMIENTO AS typeId,
                                           ID_UBICACION_DESTINO AS locationId,
                                           ID_TERCERO AS institutionId,
                                           MOTIVO AS reason
                                    FROM   INV.MOVIMIENTO
                                    WHERE  CLAVE_IDEMPOTENCIA = @LGCLAVE
                                           AND ID_USUARIO_SOLICITA = @LIUSUARI
                                           AND SEC.fnPuedeActivo(@LIUSUARI, ID_ACTIVO) = 1;
                                END
                            ELSE
                                THROW 51002, N'Consulta de contexto inválida.', 1;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
```

### INV.CON_UBICACION

Operaciones locales: 1 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : INV.CON_UBICACION
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.CON_UBICACION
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
```

### INV.SQL_ACTIVO

Operaciones locales: 1 = Registrar unidad; 2 = Activo Editar; 3 = Activo Eliminar; 4 = Activo Cambiar Nombre.

```sql
/*
 PROCEDIMIENTO : INV.SQL_ACTIVO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE [INV].[SQL_ACTIVO]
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
```

### INV.SQL_EGRESO

Operaciones locales: 1 = Egreso Documento.

```sql
/*
    PROCEDIMIENTO : INV.SQL_EGRESO
    PROPÓSITO     : OPERACIONES AUTORIZADAS DEL MÓDULO
    TIPOS         : 1
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    El SP interno administra la transacción; no se agrega un segundo COMMIT.
    Implementación de INV.sp_EgresoDocumento; conserva validación, alcance y transacción.
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [INV].[SQL_EGRESO]
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL,
    @LIIDREGI      BIGINT=NULL,
    @LIDOCUME      INT=NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- TIPO 1: EGRESO DOCUMENTO
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                IF SEC.fnEsAdministrador(@LIUSUARI) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 1502) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 1501) = 0
                    THROW 51003, N'Solo un administrador puede asociar documentos de salida.', 1;
                BEGIN TRANSACTION;
                BEGIN TRY
                    IF NOT EXISTS (SELECT 1
                                   FROM   INV.EGRESO WITH (UPDLOCK, HOLDLOCK)
                                   WHERE  ID_EGRESO = @LIIDREGI)
                        THROW 51004, N'Egreso inexistente.', 1;
                    IF EXISTS (SELECT 1
                               FROM   INV.MOVIMIENTO
                               WHERE  ID_EGRESO = @LIIDREGI
                                      AND SEC.fnPuedeMovimientoEgreso(@LIUSUARI, ID_MOVIMIENTO) = 0)
                        THROW 51003, N'Egreso fuera de alcance.', 1;
                    IF NOT EXISTS (SELECT 1
                                   FROM   DOC.DOCUMENTO WITH (UPDLOCK, HOLDLOCK)
                                   WHERE  ID_DOCUMENTO = @LIDOCUME
                                          AND ESTADO_REGISTRO = 1
                                          AND (ID_USUARIO = @LIUSUARI
                                               OR EXISTS (SELECT 1
                                                          FROM   SEC.USUARIO_ALCANCE
                                                          WHERE  ID_USUARIO = @LIUSUARI
                                                                 AND ID_UBICACION IS NULL)))
                        THROW 51003, N'Documento inexistente o fuera de alcance.', 1;
                    IF NOT EXISTS (SELECT 1
                                   FROM   DOC.EGRESO_DOCUMENTO
                                   WHERE  ID_EGRESO = @LIIDREGI
                                          AND ID_DOCUMENTO = @LIDOCUME)
                        BEGIN
                            INSERT  DOC.EGRESO_DOCUMENTO
                            VALUES (@LIIDREGI, @LIDOCUME);
                            INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                            VALUES            (@LIUSUARI, 150, 1502, @LIIDREGI);
                        END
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
```

### INV.SQL_FAMILIA

Operaciones locales: 1 = Registrar familia de producto.

```sql
/*
 PROCEDIMIENTO : INV.SQL_FAMILIA
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.SQL_FAMILIA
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
```

### INV.SQL_INGRESO

Operaciones locales: 1 = Registrar ingreso; 3 = Anular ingreso.

```sql
/*
 PROCEDIMIENTO : INV.SQL_INGRESO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.SQL_INGRESO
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
```

### INV.SQL_INVENTARIO

Operaciones locales: 1 = Inventario Registrar.

```sql
/*
 PROCEDIMIENTO : INV.SQL_INVENTARIO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE [INV].[SQL_INVENTARIO]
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
```

### INV.SQL_MANTENIMIENTO

Operaciones locales: 1 = Registrar mantenimiento.

```sql
/*
 PROCEDIMIENTO : INV.SQL_MANTENIMIENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.SQL_MANTENIMIENTO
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
```

### INV.SQL_MOVIMIENTO

Operaciones locales: 1 = Lote Movimiento Reservar; 2 = Movimiento Vincular Lote; 3 = Solicitar movimiento; 4 = Autorizar movimiento; 5 = Despachar movimiento; 6 = Recibir movimiento.

```sql
/*
 PROCEDIMIENTO : INV.SQL_MOVIMIENTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE [INV].[SQL_MOVIMIENTO]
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
```

### INV.SQL_PRODUCTO

Operaciones locales: 1 = Guardar modelo de producto.

```sql
/*
 PROCEDIMIENTO : INV.SQL_PRODUCTO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.SQL_PRODUCTO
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
```

### INV.SQL_PROVEEDOR

Operaciones locales: 1 = Guardar proveedor o institución; 3 = Dar de baja proveedor.

```sql
/*
 PROCEDIMIENTO : INV.SQL_PROVEEDOR
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.SQL_PROVEEDOR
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
```

### INV.SQL_REGISTRO

```sql
/*
 PROCEDIMIENTO : INV.SQL_REGISTRO
 PROPÓSITO : ADAPTADOR PARA LLAMADORES ANTERIORES
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.SQL_REGISTRO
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
```

### INV.SQL_UBICACION

Operaciones locales: 1 = Guardar ubicación; 3 = Eliminar ubicación.

```sql
/*
 PROCEDIMIENTO : INV.SQL_UBICACION
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE INV.SQL_UBICACION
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
```

### INV.SQL_VALORACION

Operaciones locales: 1 = Valoracion Inicial.

```sql
/*
    PROCEDIMIENTO : INV.SQL_VALORACION
    PROPÓSITO     : OPERACIONES AUTORIZADAS DEL MÓDULO
    TIPOS         : 1
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    El SP interno administra la transacción; no se agrega un segundo COMMIT.
    Implementación de INV.sp_ValoracionInicial; conserva validación, alcance y transacción.
    Solo permite completar una fecha pendiente; no altera costo ni política ya registrados.
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [INV].[SQL_VALORACION]
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL,
    @LIACTIVO      INT=NULL,
    @LXDATOSX      XML=NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- TIPO 1: VALORACION INICIAL
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 301) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 302) = 0
                   OR SEC.fnTienePermiso(@LIUSUARI, 504) = 0
                    THROW 51003, N'Permiso insuficiente para valorar activos existentes.', 1;
                DECLARE @LNPRECIO AS DECIMAL (18, 2) = TRY_CAST (@LXDATOSX.value('(/request/unitPrice/text())[1]', 'nvarchar(50)') AS DECIMAL (18, 2)), @LICATEGO AS INT = TRY_CAST (@LXDATOSX.value('(/request/accountingCategoryId/text())[1]', 'nvarchar(20)') AS INT), @LSFECHAT AS NVARCHAR (30) = NULLIF (@LXDATOSX.value('(/request/availableForUseDate/text())[1]', 'nvarchar(30)'), N''), @LDFECHA AS DATE;
                SET @LDFECHA = TRY_CAST (@LSFECHAT AS DATE);
                IF @LNPRECIO IS NULL
                   OR @LNPRECIO NOT BETWEEN 0 AND 999999999999.99
                   OR (@LSFECHAT IS NOT NULL
                       AND @LDFECHA IS NULL)
                    THROW 51002, N'Precio o fecha de puesta en uso inválidos.', 1;
                BEGIN TRY
                    BEGIN TRANSACTION;
                    IF NOT EXISTS (SELECT 1
                                   FROM   INV.ACTIVO WITH (UPDLOCK, HOLDLOCK)
                                   WHERE  ID_ACTIVO = @LIACTIVO
                                          AND ESTADO_REGISTRO IN (10, 11)
                                          AND SEC.fnPuedeActivo(@LIUSUARI, ID_ACTIVO) = 1)
                        THROW 51003, N'Activo fuera de alcance o con salida/anulación definitiva.', 1;
                    IF EXISTS (SELECT 1
                               FROM   INV.ACTIVO_VALORACION
                               WHERE  ID_ACTIVO = @LIACTIVO)
                        BEGIN
                            UPDATE  INV.ACTIVO_VALORACION
                                SET FECHA_USO = @LDFECHA
                            WHERE   ID_ACTIVO = @LIACTIVO
                                    AND FECHA_USO IS NULL
                                    AND PRECIO = @LNPRECIO
                                    AND ID_CATEGORIA = @LICATEGO
                                    AND @LDFECHA IS NOT NULL;
                            IF @@ROWCOUNT = 0
                                THROW 51009, N'La valoración ya existe. Solo puede completar una fecha de uso pendiente.', 1;
                        END
                    ELSE
                        BEGIN
                            INSERT INV.ACTIVO_VALORACION (ID_ACTIVO, ID_CATEGORIA, CATEGORIA, CUENTA, REVISION, PRECIO, RESIDUAL, DEPRECIABLE, VIDA_MESES, FECHA_USO, ID_USUARIO)
                            SELECT @LIACTIVO,
                                   ID_CATEGORIA,
                                   NOMBRE,
                                   CUENTA,
                                   REVISION,
                                   @LNPRECIO,
                                   ROUND(@LNPRECIO * RESIDUAL_PORCENTAJE / 100, 2),
                                   DEPRECIABLE,
                                   VIDA_MESES,
                                   @LDFECHA,
                                   @LIUSUARI
                            FROM   INV.POLITICA_DEPRECIACION WITH (HOLDLOCK)
                            WHERE  ID_CATEGORIA = @LICATEGO;
                            IF @@ROWCOUNT = 0
                                THROW 51002, N'Seleccione una categoría contable válida.', 1;
                        END
                    INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO, DETALLE)
                    VALUES            (@LIUSUARI, 30, 2, @LIACTIVO, LEFT(N'Valoración inicial PEN: ' + CONVERT (NVARCHAR (MAX), @LXDATOSX), 500));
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
```

### SEC.CON_ROL

Operaciones locales: 1 = Rol Permisos; 2 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : SEC.CON_ROL
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE [SEC].[CON_ROL]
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
```

### SEC.CON_USUARIO

Operaciones locales: 1 = Version Clave; 2 = Login; 3 = Identidad; 4 = Usuario Asignaciones; 5 = Listado autorizado de la entidad.

```sql
/*
 PROCEDIMIENTO : SEC.CON_USUARIO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE [SEC].[CON_USUARIO]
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
```

### SEC.SQL_RECUPERACION

Operaciones locales: 1 = Recuperacion Solicitar; 2 = Recuperacion Intentar; 3 = Recuperacion Completar.

```sql
/*
    PROCEDIMIENTO : SEC.SQL_RECUPERACION
    PROPÓSITO     : OPERACIONES AUTORIZADAS DEL MÓDULO
    TIPOS         : 1, 2, 3
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    El SP interno administra la transacción; no se agrega un segundo COMMIT.
    Implementación de SEC.sp_RecuperacionSolicitar; conserva validación, alcance y transacción.
    Implementación de SEC.sp_RecuperacionIntentar; conserva validación, alcance y transacción.
    Orden de bloqueo consistente con solicitar: usuario y después su código.
    Implementación de SEC.sp_RecuperacionCompletar; conserva validación, alcance y transacción.
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [SEC].[SQL_RECUPERACION]
(
    @LITIPSQL      INT,
    @LSCORREO      NVARCHAR(150)=NULL,
    @LGSOLICI      UNIQUEIDENTIFIER=NULL,
    @LVHASH        VARBINARY(32)=NULL,
    @LSCLAVE       VARCHAR(100)=NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2, 3)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- TIPO 1: RECUPERACION SOLICITAR
        IF @LITIPSQL = 1
            BEGIN
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                BEGIN TRANSACTION;
                BEGIN TRY
                    DECLARE @LIUSUARI AS INT, @LSEMAIL AS NVARCHAR (150);
                    SELECT @LIUSUARI = ID_USUARIO,
                           @LSEMAIL = CORREO
                    FROM   SEC.USUARIO WITH (UPDLOCK, HOLDLOCK)
                    WHERE  CORREO = @LSCORREO
                           AND ESTADO_REGISTRO = 1;
                    IF @LIUSUARI IS NULL
                       OR EXISTS (SELECT 1
                                  FROM   SEC.RECUPERACION_CLAVE
                                  WHERE  ID_USUARIO = @LIUSUARI
                                         AND FECHA > DATEADD(SECOND, -60, SYSUTCDATETIME()))
                       OR (SELECT COUNT(*)
                           FROM   SEC.RECUPERACION_CLAVE
                           WHERE  ID_USUARIO = @LIUSUARI
                                  AND FECHA > DATEADD(HOUR, -1, SYSUTCDATETIME())) >= 5
                        BEGIN
                            COMMIT TRANSACTION;
                            SELECT CAST (NULL AS NVARCHAR (150)) AS email
                            WHERE  1 = 0;
                            RETURN;
                        END
                    UPDATE  SEC.RECUPERACION_CLAVE
                        SET USADO = 1
                    WHERE   ID_USUARIO = @LIUSUARI
                            AND USADO = 0;
                    INSERT  SEC.RECUPERACION_CLAVE (ID_SOLICITUD, ID_USUARIO, HASH_CODIGO, EXPIRA)
                    VALUES                        (@LGSOLICI, @LIUSUARI, @LVHASH, DATEADD(MINUTE, 10, SYSUTCDATETIME()));
                    COMMIT TRANSACTION;
                    SELECT @LSEMAIL AS email;
                END TRY
                BEGIN CATCH
                    IF @@TRANCOUNT > 0
                        ROLLBACK;
                    THROW;
                END CATCH
                RETURN;
            END
        -- TIPO 2: RECUPERACION INTENTAR
        IF @LITIPSQL = 2
            BEGIN
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                BEGIN TRANSACTION;
                BEGIN TRY
                    DECLARE @LVSTORED AS VARBINARY (32), @LIN AS INT, @LDEXPIRE AS DATETIME2, @LBUSED AS BIT, @LIUSUA01 AS INT, @LBVALID AS BIT = 0;
                    SELECT @LIUSUA01 = ID_USUARIO
                    FROM   SEC.RECUPERACION_CLAVE
                    WHERE  ID_SOLICITUD = @LGSOLICI;
                    DECLARE @LIPROBE AS INT;
                    SELECT @LIPROBE = ID_USUARIO
                    FROM   SEC.USUARIO WITH (UPDLOCK, HOLDLOCK)
                    WHERE  ID_USUARIO = @LIUSUA01;
                    SELECT @LVSTORED = HASH_CODIGO,
                           @LIN = INTENTOS,
                           @LDEXPIRE = EXPIRA,
                           @LBUSED = USADO,
                           @LIUSUA01 = ID_USUARIO
                    FROM   SEC.RECUPERACION_CLAVE WITH (UPDLOCK, HOLDLOCK)
                    WHERE  ID_SOLICITUD = @LGSOLICI;
                    IF @LVSTORED IS NOT NULL
                       AND @LBUSED = 0
                       AND @LIN < 5
                       AND @LDEXPIRE > SYSUTCDATETIME()
                        BEGIN
                            UPDATE  SEC.RECUPERACION_CLAVE
                                SET INTENTOS = INTENTOS + 1
                            WHERE   ID_SOLICITUD = @LGSOLICI;
                            IF @LVSTORED = @LVHASH
                               AND EXISTS (SELECT 1
                                           FROM   SEC.USUARIO
                                           WHERE  ID_USUARIO = @LIUSUA01
                                                  AND ESTADO_REGISTRO = 1)
                                SET @LBVALID = 1;
                        END
                    COMMIT TRANSACTION;
                    SELECT @LBVALID AS valid;
                END TRY
                BEGIN CATCH
                    IF @@TRANCOUNT > 0
                        ROLLBACK;
                    THROW;
                END CATCH
                RETURN;
            END
        -- TIPO 3: RECUPERACION COMPLETAR
        IF @LITIPSQL = 3
            BEGIN
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                BEGIN TRANSACTION;
                BEGIN TRY
                    DECLARE @LIUSUA02 AS INT, @LBVALI01 AS BIT = 0;
                    SELECT @LIUSUA02 = ID_USUARIO
                    FROM   SEC.RECUPERACION_CLAVE
                    WHERE  ID_SOLICITUD = @LGSOLICI;
                    DECLARE @LIPROB01 AS INT;
                    SELECT @LIPROB01 = ID_USUARIO
                    FROM   SEC.USUARIO WITH (UPDLOCK, HOLDLOCK)
                    WHERE  ID_USUARIO = @LIUSUA02;
                    SET @LIUSUA02 = NULL;
                    SELECT @LIUSUA02 = r.ID_USUARIO
                    FROM   SEC.RECUPERACION_CLAVE AS r WITH (UPDLOCK, HOLDLOCK)
                    WHERE  ID_SOLICITUD = @LGSOLICI
                           AND HASH_CODIGO = @LVHASH
                           AND USADO = 0
                           AND INTENTOS BETWEEN 1 AND 5
                           AND EXPIRA > SYSUTCDATETIME();
                    IF @LIUSUA02 IS NOT NULL
                        BEGIN
                            UPDATE  SEC.USUARIO
                                SET PASSWORD_HASH = @LSCLAVE,
                                    VERSION_CLAVE = VERSION_CLAVE + 1
                            WHERE   ID_USUARIO = @LIUSUA02
                                    AND ESTADO_REGISTRO = 1;
                            IF @@ROWCOUNT = 1
                                BEGIN
                                    UPDATE  SEC.RECUPERACION_CLAVE
                                        SET USADO = 1
                                    WHERE   ID_USUARIO = @LIUSUA02
                                            AND USADO = 0;
                                    INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO, DETALLE)
                                    VALUES            (@LIUSUA02, 90, 903, @LIUSUA02, N'Contraseña restablecida por correo');
                                    SET @LBVALI01 = 1;
                                END
                        END
                    COMMIT TRANSACTION;
                    SELECT @LBVALI01 AS valid;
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
```

### SEC.SQL_ROL

Operaciones locales: 1 = Guardar rol y permisos.

```sql
/*
 PROCEDIMIENTO : SEC.SQL_ROL
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE SEC.SQL_ROL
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
```

### SEC.SQL_USUARIO

Operaciones locales: 1 = Usuario Guardar; 2 = Bootstrap.

```sql
/*
    PROCEDIMIENTO : SEC.SQL_USUARIO
    PROPÓSITO     : OPERACIONES AUTORIZADAS DEL MÓDULO
    TIPOS         : 1, 2
    CONTRATO      : PARÁMETROS JDBC; TIPOS Y ALIAS DE RESULTADO CONSERVADOS.
    NOTAS DE IMPLEMENTACIÓN CONSERVADAS:
    El SP interno administra la transacción; no se agrega un segundo COMMIT.
    Implementación de SEC.sp_UsuarioGuardar; conserva validación, alcance y transacción.
    GUI_CORREO_UNICO: dentro del bloqueo global, antes de modificar cuenta o permisos.
    GUI_VERSION_CLAVE
    GUI_INVALIDAR_RECUPERACIONES
    Implementación de SEC.sp_Bootstrap; conserva validación, alcance y transacción.
    Propaga el error original; no confirma ni revierte la transacción del llamador.
*/
CREATE PROCEDURE [SEC].[SQL_USUARIO]
(
    @LITIPSQL      INT,
    @LIUSUARI      INT=NULL,
    @LIIDREGI      INT=NULL,
    @LSUSUARI      NVARCHAR(80)=NULL,
    @LSNOMBRE      NVARCHAR(150)=NULL,
    @LSCORREO      NVARCHAR(150)=NULL,
    @LSHASH        VARCHAR(100)=NULL,
    @LIESTADO      INT=NULL,
    @LXROLES       XML=NULL,
    @LXALCANC      XML=NULL,
    @LBGLOBAL      BIT=NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @LITIPSQL IS NULL
       OR @LITIPSQL NOT IN (1, 2)
        THROW 51002, N'Tipo de operación no válido.', 1;
    BEGIN TRY
        -- TIPO 1: USUARIO GUARDAR
        IF @LITIPSQL = 1
            BEGIN
                IF @LIUSUARI IS NULL
                   OR @LIUSUARI <= 0
                    THROW 51003, N'Sesión no válida.', 1;
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                IF SEC.fnTienePermiso(@LIUSUARI, 902) = 0
                    THROW 51003, N'No puede gestionar usuarios.', 1;
                IF @LIESTADO NOT IN (0, 1)
                    THROW 51002, N'Estado de usuario inválido.', 1;
                IF @LIIDREGI = @LIUSUARI
                    THROW 51002, N'No cambie sus propios roles, estado o alcance desde este formulario.', 1;
                IF NOT EXISTS (SELECT 1
                               FROM   SEC.USUARIO_ALCANCE
                               WHERE  ID_USUARIO = @LIUSUARI
                                      AND ID_UBICACION IS NULL)
                    THROW 51003, N'La administración de usuarios requiere alcance global.', 1;
                BEGIN TRY
                    BEGIN TRANSACTION;
                    DECLARE @LILOCK AS INT;
                    EXECUTE @LILOCK = sys.sp_getapplock @Resource = 'GUI_SEGURIDAD', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
                    IF @LILOCK < 0
                        THROW 51009, N'Seguridad ocupada.', 1;
                    SET @LSCORREO = LOWER(LTRIM(RTRIM(@LSCORREO)));
                    IF LEN(@LSCORREO) < 4
                       OR CHARINDEX(NCHAR(9), @LSCORREO) > 0
                       OR CHARINDEX(NCHAR(10), @LSCORREO) > 0
                       OR CHARINDEX(NCHAR(13), @LSCORREO) > 0
                        THROW 51002, N'Indique un correo válido.', 1;
                    IF EXISTS (SELECT 1
                               FROM   SEC.USUARIO
                               WHERE  CORREO = @LSCORREO
                                      AND (@LIIDREGI IS NULL
                                           OR ID_USUARIO <> @LIIDREGI))
                        THROW 51002, N'Este correo ya pertenece a otra cuenta.', 1;
                    IF @LIIDREGI IS NULL
                        BEGIN
                            IF @LSHASH IS NULL
                                THROW 51002, N'Contraseña requerida.', 1;
                            INSERT  SEC.USUARIO (USERNAME, NOMBRE, CORREO, PASSWORD_HASH, ESTADO_REGISTRO)
                            VALUES             (@LSUSUARI, @LSNOMBRE, @LSCORREO, @LSHASH, @LIESTADO);
                            SET @LIIDREGI = SCOPE_IDENTITY();
                        END
                    ELSE
                        BEGIN
                            UPDATE  SEC.USUARIO
                                SET USERNAME        = @LSUSUARI,
                                    NOMBRE          = @LSNOMBRE,
                                    CORREO          = @LSCORREO,
                                    PASSWORD_HASH   = COALESCE (@LSHASH, PASSWORD_HASH),
                                    VERSION_CLAVE   = VERSION_CLAVE + CASE WHEN @LSHASH IS NULL THEN 0 ELSE 1 END,
                                    ESTADO_REGISTRO = @LIESTADO
                            WHERE   ID_USUARIO = @LIIDREGI;
                            IF @@ROWCOUNT = 0
                                THROW 51004, N'Usuario inexistente.', 1;
                        END
                    UPDATE  SEC.RECUPERACION_CLAVE
                        SET USADO = 1
                    WHERE   ID_USUARIO = @LIIDREGI
                            AND USADO = 0;
                    DELETE SEC.USUARIO_ROL
                    WHERE  ID_USUARIO = @LIIDREGI;
                    INSERT SEC.USUARIO_ROL
                    SELECT @LIIDREGI,
                           x.n.value('(text())[1]', 'int')
                    FROM   @LXROLES.nodes('/request/item') AS x(n);
                    DELETE SEC.USUARIO_ALCANCE
                    WHERE  ID_USUARIO = @LIIDREGI;
                    IF @LBGLOBAL = 1
                        INSERT  SEC.USUARIO_ALCANCE (ID_USUARIO, ID_UBICACION)
                        VALUES                     (@LIIDREGI, NULL);
                    ELSE
                        INSERT SEC.USUARIO_ALCANCE (ID_USUARIO, ID_UBICACION)
                        SELECT @LIIDREGI,
                               x.n.value('(text())[1]', 'int')
                        FROM   @LXALCANC.nodes('/request/item') AS x(n);
                    IF NOT EXISTS (SELECT 1
                                   FROM   SEC.USUARIO AS u
                                          INNER JOIN
                                          SEC.USUARIO_ROL AS ur
                                          ON ur.ID_USUARIO = u.ID_USUARIO
                                          INNER JOIN
                                          SEC.USUARIO_ALCANCE AS a
                                          ON a.ID_USUARIO = u.ID_USUARIO
                                   WHERE  u.ESTADO_REGISTRO = 1
                                          AND ur.ID_ROL = 1
                                          AND a.ID_UBICACION IS NULL)
                        THROW 51002, N'Debe conservar un administrador de recuperación con alcance global.', 1;
                    INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO)
                    VALUES            (@LIUSUARI, 90, 902, @LIIDREGI);
                    COMMIT TRANSACTION;
                    SELECT @LIIDREGI AS id;
                END TRY
                BEGIN CATCH
                    IF @@TRANCOUNT > 0
                        ROLLBACK;
                    THROW;
                END CATCH
                RETURN;
            END
        -- TIPO 2: BOOTSTRAP
        IF @LITIPSQL = 2
            BEGIN
                SET NOCOUNT ON;
                SET XACT_ABORT ON;
                BEGIN TRANSACTION;
                DECLARE @LILOCK01 AS INT;
                EXECUTE @LILOCK01 = sys.sp_getapplock @Resource = 'GUI_SEGURIDAD', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
                IF @LILOCK01 < 0
                    BEGIN
                        ROLLBACK;
                        THROW 51009, N'Seguridad ocupada.', 1;
                    END
                IF EXISTS (SELECT 1
                           FROM   SEC.USUARIO)
                    BEGIN
                        COMMIT TRANSACTION;
                        RETURN;
                    END
                INSERT  SEC.USUARIO (USERNAME, NOMBRE, CORREO, PASSWORD_HASH)
                VALUES             (@LSUSUARI, @LSNOMBRE, @LSCORREO, @LSHASH);
                DECLARE @LIIDRE01 AS INT = SCOPE_IDENTITY();
                INSERT  SEC.USUARIO_ROL
                VALUES (@LIIDRE01, 1);
                INSERT  SEC.USUARIO_ALCANCE (ID_USUARIO, ID_UBICACION)
                VALUES                     (@LIIDRE01, NULL);
                INSERT  AUD.EVENTO (ID_USUARIO, MODULO, ACCION, ID_REGISTRO, DETALLE)
                VALUES            (@LIIDRE01, 90, 902, @LIIDRE01, N'Creación inicial del administrador');
                COMMIT TRANSACTION;
                RETURN;
            END
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
```

### SYST.SQL_PARAMETRO

Operaciones locales: 1 = Registrar parámetro.

```sql
/*
 PROCEDIMIENTO : SYST.SQL_PARAMETRO
 PROPÓSITO : CONSULTAS U OPERACIONES EXCLUSIVAS DE LA ENTIDAD
 CONVENCIÓN : @LITIPSQL local; LI entero, LS texto, LN decimal, LD fecha, LB bit, LX XML.
 SEGURIDAD : conserva permisos, alcance por ubicación, bloqueos, transacciones y auditoría.
 CONTRATO : conserva alias de resultado y tipos JDBC. No modifica políticas contables.
*/
CREATE PROCEDURE SYST.SQL_PARAMETRO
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
```
