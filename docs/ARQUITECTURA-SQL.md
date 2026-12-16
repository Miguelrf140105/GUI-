# Procedimientos SQL por entidad

GUI organiza los SP según el patrón confirmado de BDKM: `CON_ENTIDAD` para
consultas, `SQL_ENTIDAD` para operaciones y `@LITIPSQL` para seleccionar una
operación local. Las consultas y escrituras se implementan dentro del SP de la
entidad. La migración 47 separa los antiguos despachadores genéricos.

## Recorrido de una petición

Angular → controlador REST → servicio Java → interfaz DAO → DAO parametrizado →
CON_/SQL_ de la entidad → tablas relacionadas mediante PK y FK.

Java conserva las reglas del caso de uso y la autorización de la API. SQL vuelve
a validar permisos, alcance e invariantes bajo los bloqueos y transacciones
existentes. El cliente no elige el nombre del SP ni el usuario ejecutor.
Los nombres que utiliza JDBC proceden exclusivamente de constantes del DAO.

## Nombres y operaciones

| Entidad | Consulta | Operación |
|---|---|---|
| Unidades de inventario | INV.CON_ACTIVO | INV.SQL_ACTIVO |
| Movimientos | INV.CON_MOVIMIENTO | INV.SQL_MOVIMIENTO |
| Ubicaciones | INV.CON_UBICACION | INV.SQL_UBICACION |
| Mantenimiento | INV.CON_MANTENIMIENTO | INV.SQL_MANTENIMIENTO |
| Documentos | DOC.CON_DOCUMENTO | DOC.SQL_DOCUMENTO |
| Proveedores e instituciones | INV.CON_PROVEEDOR | INV.SQL_PROVEEDOR |
| Ingresos | INV.CON_INGRESO | INV.SQL_INGRESO |
| Roles | SEC.CON_ROL | SEC.SQL_ROL |
| Usuarios | SEC.CON_USUARIO | SEC.SQL_USUARIO |

Los SP auxiliares conservan su función: catálogos de selección, contexto de
servicio, idempotencia, fotografías, adjuntos, valoración y recuperación de
contraseñas. El catálogo completo, los tipos de operación y las firmas están
versionados en `gui-backend/database/contracts/procedures.json`.

```sql
-- Listado autorizado de unidades, con una fila adicional para detectar otra página.
EXEC INV.CON_ACTIVO @LITIPSQL=7,@LIUSUARI=1,@LIOFFSET=0,@LITOMAR=11;
-- El tipo 1 corresponde al listado de movimientos de esta entidad.
EXEC INV.CON_MOVIMIENTO @LITIPSQL=1,@LIUSUARI=1,@LIOFFSET=0,@LITOMAR=11;
-- Consulta por código de grupo; el filtro se aplica antes de paginar.
EXEC INV.CON_CONFIGURACION @LITIPSQL=2,@LIUSUARI=1,
 @LSCODGRU=N'TIPO_DOCUMENTO',@LIOFFSET=0,@LITOMAR=11;
```

Cada selector pertenece a su SP. En SQL_ACTIVO, 1 registra una unidad, 2 edita
su ficha, 3 realiza la baja lógica y 4 conserva la corrección de nombre anterior.
En SQL_MOVIMIENTO, 1 reserva un lote, 2 lo vincula, 3 solicita, 4 autoriza,
5 despacha y 6 recibe. Los números de permisos y eventos de auditoría conservan
sus valores históricos; no se sustituyen por estos tipos locales.

Los parámetros mantienen los prefijos de BDKM: LI entero, LS texto, LN decimal,
LD fecha, LB booleano y LT tabla. GUI utiliza también LX para XML, LG para GUID
y LV para binarios. Los tipos y precisiones SQL no cambian. Los importes siguen
usando DECIMAL(18,2) y BigDecimal en Java.

## Compatibilidad y datos

INV.CON_LISTADO e INV.SQL_REGISTRO se mantienen únicamente como adaptadores de
los llamadores anteriores. No contienen las implementaciones. Java y el alta
por lotes de SQL_INVENTARIO llaman directamente a los SP de las entidades.
Los nombres sp_ anteriores conservan sus firmas por compatibilidad.

La migración no crea ni renombra tablas, no cambia IDs ni altera FK. La base
principal conserva 41 tablas con PK y 93 relaciones habilitadas y validadas.
ID_ACTIVO, CODIGO_PATRIMONIAL y TOKEN_QR mantienen sus funciones independientes.
Los grupos se relacionan mediante su FK y código, sin inferirlos del prefijo del ID.

La edición completa sigue reservada al administrador. Ubicación y estado se
modifican mediante sus flujos. La política contable continúa siendo configuración
del proyecto y conserva las tasas del Excel sin inventar valores.

## Migración y verificación

SQL Server 2014 requiere CREATE y ALTER separados. La migración 47 crea solo los
nombres que faltan y publica las definiciones mediante ALTER dentro de una
transacción. Usa `:ON ERROR EXIT` y se ejecuta con `sqlcmd -b`. Requiere la 46.
En copias aisladas se sustituyen las referencias GUI_BF por su base de archivos.

Publicar SQL y Java de forma coordinada, con la API detenida. La cuenta de
aplicación necesita EXECUTE sobre los contratos usados, incluidos los esquemas
AUD y SYST; no necesita permisos DML sobre las tablas ni db_owner.

Install-Database.ps1 incorpora la 47 y comprueba todos los archivos antes de
conectarse. Esta copia no contiene los scripts base 00–40; el instalador se
detiene si faltan. No se reconstruyen tablas a partir de supuestos.

La regresión SQL solo se habilita con gui.edit.testUrl dirigido a una copia
GUI_EDIT_TEST_. Conserva una referencia independiente de las consultas de la 46
en src/test/resources/sql/47-listado-anterior.sql. Compara resultados y rechazos
para Administrador, Avanzado y Limitado. Las pruebas también recorren edición,
galerías y solicitud, autorización, despacho y recepción de movimientos.

La publicación del 15 de diciembre de 2026 pasó 44 pruebas Java activas,
28 comprobaciones HTTP de permisos en la copia y 58 lecturas de los 14 módulos en
la principal. Se verificaron respaldos COPY_ONLY con CHECKSUM de GUI_BP y GUI_BF.
Las huellas SHA-256 de las 43 tablas de ambas bases coincidieron antes y después.
La evidencia local está en .runtime/main-migration-47-deployment.json.

Las definiciones exportadas de GUI_BP están en ESTRUCTURA-GUI_BP.md. Una pestaña
SQL ya abierta conserva su texto anterior: volver a generar Modificar en SSMS
para ver la definición publicada.
