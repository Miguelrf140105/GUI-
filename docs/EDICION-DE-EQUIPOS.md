# Editar equipos

En **Inventario → Editar equipo** se corrige una unidad física. El botón se llama **Guardar**.
El código patrimonial se muestra como texto y no forma parte del contrato de escritura.
La identidad interna y el token QR también se conservan.

## Campos

- Nombre, categoría operativa y tipo de equipo, marca, modelo y número de serie.
- Fecha de adquisición y responsable. La ubicación y el estado actuales se consultan en la ficha.
- Características definidas para el tipo, incluidas texto, números, fechas y valores sí/no.
- Categoría contable, precio unitario en soles, residual, tratamiento depreciable, vida útil y puesta en uso.
- Motivo obligatorio de la corrección.

La categoría operativa se deriva del tipo de equipo seleccionado. Al cambiar de tipo se muestran
sus características; las del tipo anterior que no correspondan no se envían. Al conservar el tipo
se pueden mantener atributos históricos que ya no estén en su configuración actual.
Una característica numérica de cero se conserva como cero, sin tratarla como vacía.

La ubicación y el estado se cambian mediante **Solicitar movimiento**, con el permiso 402 y el
flujo existente de autorización, despacho y recepción. Si hay un borrador, debe guardarse o
cancelarse primero. El editor rechaza cualquier cambio directo de ubicación o estado, tanto
en Java como en SQL, incluso si se manipula el cliente. Las donaciones y bajas se confirman en
Egresos. Una salida confirmada no se reactiva desde la ficha. Cambiar el responsable no concede
roles, permisos ni alcance de acceso a esa cuenta.

Los comprobantes, la recepción original, los eventos anteriores y sus identificadores se conservan.
La fecha de adquisición corregida pertenece a la unidad y no modifica la fecha de una recepción
compartida. Las fotos y documentos siguen administrándose desde la ficha existente.

## Reglas y persistencia

`ActivoEdicionController → ActivoEdicionService → IActivoEdicionDAO / ActivoEdicionDAO`.
Java comprueba tipos de características, obligatoriedad, duplicados, residual, fechas y estados.
SQL mantiene la atomicidad y vuelve a verificar permiso, alcance, versiones y restricciones bajo bloqueo.
Comparte el bloqueo de seguridad con la administración de usuarios y roles, para coordinar
las revocaciones. La sesión determina el actor; los campos desconocidos del JSON se rechazan.

Se requieren los permisos 301, 302 y 504. Los procedimientos son:

- `INV.sp_ActivoEdicionObtener`: ficha completa y versiones de concurrencia.
- `INV.sp_ActivoEdicionCampos`: definiciones y requisitos del tipo.
- `INV.sp_ActivoEditar`: confirmación transaccional de la corrección.

Las versiones de fila se transmiten como hexadecimales de 16 caracteres. SQL Server 2014 requiere
convertir explícitamente `timestamp` a `varbinary` antes de producir ese hexadecimal.
También se compara la versión de la valoración: una actualización independiente de su fecha de uso
no puede sobrescribirse desde un borrador antiguo.

Una UUID por envío hace idempotente el reintento del mismo contenido. Una clave reutilizada con
otros datos se rechaza. El formulario conserva el borrador ante un fallo y ofrece **Recargar ficha**
para recuperar la revisión vigente. Los avisos usan el contenedor común y duran cinco segundos.

La marca, modelo y tipo comerciales son referencias compartidas. Cuando cambian, se crea una
referencia propia y se reasigna solo esta unidad. No se reutilizan referencias coincidentes de
otros equipos: eso podría vincular fotografías ajenas al alcance del usuario. Nunca se actualiza
la referencia original afectando otros equipos. Se copian únicamente las fotos activas de la
referencia original y sus binarios sin modificar ni eliminar los originales. Un
archivo faltante revierte toda la corrección. Los binarios se confirman en la misma transacción local.

`INV.ACTIVO_EDICION` conserva motivo, actor, solicitud completa y las imágenes XML anterior y
posterior. Un trigger rechaza UPDATE y DELETE del historial. `AUD.EVENTO` registra la acción.
La edición no escribe eventos operativos en el Kardex. Esos eventos siguen perteneciendo a los
flujos de Movimientos y Egresos.

## Valoración

Los importes se reciben como decimales y se calculan con `BigDecimal` en Java. En el formulario
de edición se capturan como texto decimal (punto o coma), evitando calcular importes contables
definitivos con `number`. La propuesta de residual del formulario usa céntimos enteros con
límites explícitos y redondeo a dos decimales. SQL conserva precio y residual en `DECIMAL(18,2)`.

La corrección individual de precio, vida útil o residual no modifica la política general de su
categoría. El valor residual no puede superar el precio; la puesta en uso no puede preceder a
la adquisición. Una valoración existente puede corregirse pero no eliminarse desde la ficha.
La consulta de depreciación usa la fecha de adquisición propia de la unidad cuando se haya corregido.

Estas modificaciones son correcciones de ficha registradas con antes/después; no generan asientos,
revaluaciones, deterioros ni tratamientos tributarios. La proyección se recalcula con los datos
corregidos. Un cambio prospectivo de estimación contable requiere su propio flujo por períodos.

## Migración y verificación

Migración: `gui-backend/database/42-edicion-completa-activo.sql`, después de la 41. No reinstala
las bases. Agrega una fecha propia a la unidad, versión a su valoración, historial de correcciones
y los procedimientos. Usar `sqlcmd -b -I -f 65001` sobre la base elegida.
Respaldar coordinadamente GUI_BP y GUI_BF y probar primero en copias aisladas, incluidas las
referencias a la base de binarios. Una cuenta de conexión con permisos mínimos necesita EXECUTE
sobre los tres procedimientos nuevos y el acceso transaccional a binarios ya usado por el sistema.

Pruebas Java: validación de características, ceros, duplicados, obligatoriedad, residual, fechas y
estados. Los filtros HTTP reales se prueban con sesión ausente, permiso insuficiente, CSRF
ausente y contraseña cambiada. El contrato rechaza códigos, identidad, roles y campos desconocidos.
La prueba optativa `ActivoEdicionSqlTest` solo admite `GUI_EDIT_TEST_` y verifica la
edición completa, código y QR inmutables, independencia de otras unidades, idempotencia, conflictos,
permisos, copia de fotos y la respuesta HTTP. También prueba lectura/escritura fuera del alcance,
referencias coincidentes con galerías ajenas, rechazo de cambios operativos y un traslado completo
después de editar el equipo. Las fixtures de seguridad, fotografías y traslado se revierten.

Pruebas Angular: carga y guardado, campos excluidos del envío, decimales con coma, borrador ante
conflictos, claves de reintento, estabilidad de los controles mientras se escribe, cancelación de
consultas al destruir el componente y uso autorizado del flujo de movimientos.
Verificación en navegador: ingreso, apertura del editor, cambio de marca y serie, guardado y
consulta del código conservado en una copia de inventario y archivos.

Para construir una vista previa sin sobrescribir el WAR que esté ejecutándose:
`mvnw.cmd package -Dgui.war.name=gui-edit-preview`. La compilación normal sigue produciendo `ROOT.war`.

Estas comprobaciones cubren el editor y sus puntos de integración; no constituyen una auditoría
exhaustiva de seguridad de todos los módulos del sistema. La migración de la base principal
debe aprobarse por separado después de revisar la vista previa.

### Prueba con cuentas no administradoras — 11 de diciembre de 2026

Se crearon dos cuentas de prueba únicamente en `GUI_EDIT_TEST_01A26592`, una con rol
**Avanzado** (ID 2) y otra con **Limitado** (ID 3). Se les dio alcance global dentro de la
copia para comprobar la restricción por rol sin confundirla con una restricción por ubicación.
No recibieron el rol Administrador ni el permiso efectivo 504.

Resultado: 28 comprobaciones HTTP correctas, 14 por cuenta. Panel, inventario y catálogos
permitidos responden 200. Lectura del editor, escritura completa con CSRF válido, cambio
de nombre por el endpoint anterior, modificación de valoración, autorización de movimientos,
asignación de rol Administrador y modificación de permisos de roles responden 403.
También se rechazaron la escritura sin CSRF y la inyección de actor/permisos en el JSON.
Los listados administrativos de usuarios y roles quedaron bloqueados. La ficha del equipo,
sus versiones de concurrencia y los perfiles de las cuentas se compararon antes/después y
permanecieron iguales. El informe técnico local no incluye contraseñas:
`.runtime/non-admin-permission-report.json`.

En navegador, ambas cuentas mostraron inventario sin botones de editar ni eliminar. La
última sesión quedó abierta con Avanzado: 25 equipos visibles y ninguna notificación de error.

La prueba detectó y permitió corregir un fallo adicional: la carga de catálogos consultaba
listas administrativas sin permiso y fallaba al no recibir un resultset. Ahora se omiten esas
consultas y se entregan listas vacías para sus claves, conservando los catálogos autorizados.
SQL mantiene sus propias validaciones. Al salir del espacio autenticado o iniciar una nueva
carga, se borran los catálogos anteriores; una respuesta tardía de otra sesión no los restaura.
Se añadieron pruebas de regresión para estas reglas. Compilaciones Java y Angular correctas;
187 pruebas Angular sin fallos. La corrección está activa en la vista previa de la copia.
