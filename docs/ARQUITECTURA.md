# Arquitectura de GUI

## Despliegue

```mermaid
flowchart LR
  U[PC / tablet / móvil] --> W[Frontend Angular 13]
  W -->|HTTPS, sesión HttpOnly y CSRF| A[Spring Boot]
  A --> S[Servicios y políticas de acceso]
  S --> P[Interfaces DAO por módulo]
  P --> J[DAO: mapeo y contratos SQL]
  J --> C[Conexion: JDBC y Hikari]
  C --> SP[Procedimientos SQL Server]
  SP --> BP[(GUI_BP)]
  SP --> BF[(GUI_BF: binarios)]
```

Un monolito modular inicialmente: no se necesitan microservicios para inventariar bienes. API sin estado de negocio en memoria; la sesión HTTP sí reside en la instancia inicial. Para varias réplicas se debe externalizar la sesión con Spring Session/Redis, compartir el rate limit y configurar un proxy TLS. Solo se implementa el límite de login por instancia.

Los controladores dependen de servicios; estos dependen de interfaces DAO específicas y modelos de dominio. Los DAO contienen las llamadas parametrizadas a SP y mapean sus resultados. Conexion encapsula JdbcTemplate y utiliza el pool administrado por Spring. El cliente no envía nombres de tablas/SP ni el ID del usuario ejecutor. Algunos listados conservan proyecciones de mapas; evolucionarlos a DTOs específicos es una mejora antes de grandes integraciones externas.

Las reglas de negocio se ejecutan en Java: destinatario de donaciones, destino de traslado, etapas permitidas, reintentos idempotentes, cantidad de unidades de un ingreso, duplicados de especificaciones, asignación de alcance, contraseñas y adjuntos. Los SP vuelven a comprobar las invariantes críticas y el alcance bajo transacción. Esa doble comprobación evita que dos peticiones concurrentes superen una validación preliminar.

El archivo 07-service-context.sql agrega lecturas autorizadas para que los servicios consulten el contexto antes de decidir. Una instalación ya existente requiere una migración revisada de los procedimientos antes de actualizar el backend; no reinstalar el esquema sobre datos existentes. No se cambia el contrato de rutas ni los nombres de propiedades JSON del frontend.

La web usa la API real. Angular se compila desde VS Code y se sirve en 4200; el backend se compila desde IntelliJ y escucha en 8081. El proxy Angular redirige `/api` al backend. El WAR contiene solo Java y sus dependencias. Las fuentes tipográficas se sirven localmente desde Angular.

## Entidades

- SYST: estados, grupos y parámetros. Tipos de documento separados de estados operativos.
- SEC: usuarios, roles, permisos y alcance por raíz de ubicación.
- INV: familias (tipos de producto), modelos ITEM, unidades ACTIVO, ubicaciones, terceros, ingresos y sus líneas, movimientos, Kardex, EAV y mantenimiento.
- DOC: metadatos documentales, relaciones M:N operación-documento y movimiento-documento, adjuntos.
- AUD: eventos inmutables de modificaciones.
- GUI_BF: archivo binario por UUID, sin credenciales ni lógica de negocio.

Los archivos y sus metadatos se insertan en una transacción local sobre la misma conexión/instancia SQL. No hay dos datasources y dos commits independientes que puedan dejar metadatos sin contenido. Se necesitan respaldos coordinados de ambas bases; si se separan de instancia deberá diseñarse outbox/compensación y almacenamiento alternativo.

## Concurrencia e historia

El registro de unidades bloquea la línea de ingreso mientras valida su capacidad. Una restricción única filtrada impide movimientos abiertos simultáneos sobre el mismo activo. Las transiciones validan el estado bajo bloqueo. La creación de una solicitud lleva una clave UUID de idempotencia: reintentar el mismo payload recupera el mismo movimiento; una solicitud distinta no puede reutilizarla.

Los cambios de ubicación y el evento de recepción se confirman en la misma transacción. Kardex y auditoría rechazan UPDATE y DELETE mediante triggers. La cuenta runtime no recibe DML sobre las tablas de negocio. Un DBA con privilegios elevados sí puede alterar las protecciones: para evidencia contra administradores se requiere una política adicional de auditoría externa/ledger/retención.

Se conservan IDs de origen/destino y una instantánea de la ruta textual en cada evento. Renombrar o reubicar ambientes no reescribe eventos anteriores. La reestructuración se serializa con application lock y se rechazan ciclos. Los tipos/niveles de espacios no se identifican por nombres de texto.

Los IDs iniciales del workflow y permisos son un contrato versionado de la aplicación, no nombres de negocio quemados en consultas. Añadir categorías/modelos no exige recompilar. Añadir una nueva acción transaccional con reglas distintas sí requiere un nuevo caso de uso y su SP.

## Seguridad

Sesión HttpOnly, SameSite Strict, cookie Secure por defecto, CSRF en mutaciones, rotación de sesión al autenticar, BCrypt con coste 12, validación de DTOs, consultas parametrizadas y autorización en backend/SP. Se consultan permisos en cada petición para no conservar privilegios revocados hasta el próximo login. Un usuario no puede modificarse sus propios privilegios en el formulario y se preserva al menos un administrador de recuperación global.

Los permisos de consulta no otorgan automáticamente permiso de escritura; el alcance se verifica también con acceso por QR/ID y descarga de archivos. Un UUID difícil de adivinar no sustituye autorización. Las tablas de auditoría registran las mutaciones; los inicios de sesión fallidos actualmente solo quedan en infraestructura/logs si se configura registro adicional.

El control de archivos admite PDF/JPEG/PNG por tamaño y firma, fuerza descarga, conserva SHA-256 y no acepta SVG/HTML. La firma no equivale a análisis antimalware: integrar escáner/cuarentena antes de archivos provenientes de terceros no confiables.

## Adaptación visual

El mismo frontend funciona en todos los tamaños: menú lateral en escritorio y desplegable en móvil. Hasta 600 px, los listados y las tablas de detalle presentan tarjetas con etiquetas por campo; mantienen los datos, los encabezados accesibles, la paginación y las mismas acciones autorizadas. Los filtros por columna del inventario se despliegan bajo demanda. En escritorio se conserva la tabla completa.

Los formularios móviles aprovechan la pantalla y mantienen el cuerpo desplazable y el pie de acciones visible. Usuarios y roles muestran casillas con etiquetas legibles; ubicaciones limita la sangría y conserva cantidades y botones táctiles de 44 px. La ficha del activo adapta pestañas, valoración, historial y adjuntos; los selectores QR y los filtros de fechas se apilan en pantallas estrechas. Las reglas están comentadas en `src/styles/_mobile.scss` y en los estilos de cada componente. Los tamaños de impresión de etiquetas QR se conservan.

## Conexión y compatibilidad

SQL Server 2014 recibe XML parametrizado desde los DAO; la API conserva JSON. XmlPayload escapa valores mediante XMLStreamWriter. Se eliminaron OPENJSON, STRING_AGG y CREATE OR ALTER. Los SP se probaron en el motor 12.x real.

La configuración normal usa variables GUI_DB_* y un único pool Hikari, ajustable con GUI_DB_POOL_MAX/MIN y GUI_DB_CONNECTION_TIMEOUT. El tamaño debe medirse contra la capacidad del servidor; más conexiones no garantizan más rendimiento.

Existe un perfil opcional jndi: SPRING_PROFILES_ACTIVE=jndi y GUI_JNDI_NAME=java:comp/env/jdbc/GUI. Requiere un contenedor que publique ese DataSource; el contenedor administra el pool. La conexión local usa Hikari y autenticación Windows, no ese perfil.

No se copian conexiones DriverManager por petición ni contraseñas en HttpSession. JdbcTemplate participa en las transacciones Spring y libera recursos. Para escalar horizontalmente siguen pendientes la sesión y el límite de intentos compartidos, proxy HTTPS, pruebas de carga y observabilidad.


### Estándar visual de acciones

Los estilos de acciones se centralizan en `gui-frontend/src/styles.scss`: botones de icono y filas de 40 × 40 px en escritorio y al menos 44 × 44 px en móvil o puntero táctil, separación de 6 px, foco visible y estado deshabilitado. La clase semántica `action-danger` identifica eliminación/retirada sin cambiar el color general de los botones; el rojo se reserva para las advertencias, según el ajuste visual solicitado. Los botones de workflow mantienen su texto y su ancho necesario, con la misma altura mínima. En ubicaciones se agrupan las acciones y se limita la sangría móvil para que los espacios anidados no ensanchen la página.

Este cambio solo afecta estilos y estructura visual de las plantillas. Se conservaron exactamente las expresiones de permisos, eventos de clic y condiciones de bloqueo de los botones; no se modificaron DTO, rutas, servicios, DAO ni procedimientos. Verificación: 163 pruebas frontend correctas, compilación de producción y navegación de módulos existentes; mediciones de botones en escritorio y 390 px, y confirmación/cancelación de eliminar sin ejecutar escrituras.

## Contratos SQL por módulo

Los DAO utilizan los contratos CON_/SQL_ con @LITIPSQL descritos en [ARQUITECTURA-SQL.md](ARQUITECTURA-SQL.md). La migración 44 debe publicarse antes del backend actualizado. La migración 45 incorpora esas validaciones y transacciones dentro de los contratos canónicos; los nombres anteriores quedan como adaptadores de compatibilidad.

La migración 46 aplica la convención de nombres BDKM y actualiza coordinadamente los parámetros JDBC de Java; véase ARQUITECTURA-SQL.md.

La migración 47 separa las consultas y operaciones por entidad. Java llama directamente a CON_ACTIVO, CON_MOVIMIENTO, SQL_UBICACION y los demás contratos específicos. CON_LISTADO y SQL_REGISTRO quedan como adaptadores de compatibilidad; los SELECT y DML están en los SP de las entidades. El catálogo versionado documenta sus operaciones locales y firmas.
