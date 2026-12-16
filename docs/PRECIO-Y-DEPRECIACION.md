# Precio y depreciación por categoría contable

## Uso

En **Configuración → Cuentas contables y depreciación** se consultan las 18 cuentas de
`CONTROL ACTIVO DETECTA IMAGENES!A145:B162`, incluidas las que no tienen política y las cuentas
de referencia. Se muestran en páginas de diez. No se crean
ni se modifican desde la interfaz, ni siquiera con rol Administrador. La API ofrece únicamente
GET en `/api/depreciation/policies`; POST, PUT, PATCH y DELETE no están publicados (405).

Las reglas se mantienen desde el proyecto: cálculo en `Depreciacion.java` y catálogo inicial en
`gui-backend/database/41-precio-depreciacion.sql`. Para agregar o revisar una política, crear una
migración incremental versionada, con sustento contable, validación, respaldo y prueba en copia.
No modificar ni reaplicar una migración histórica para intentar sobrescribir reglas existentes.
El procedimiento administrativo de revisión existente en SQL queda como herramienta de
mantenimiento; el backend no expone un DTO, servicio o DAO de escritura para invocarlo.

En **Inventario → Registrar bienes**, cada línea solicita precio **por unidad en PEN**, categoría
contable y fecha de disponibilidad para uso. El importe es el costo que Contabilidad decide incorporar
al activo; no se agrega ni se descuenta IGV automáticamente. La categoría contable es independiente
del tipo y categoría operativa: un proyector no hereda el 25% solo por compartir un grupo con laptops.

La misma línea aplica precio y política a todas sus unidades. Para distintas condiciones, registrar
recepciones separadas. Se mantienen la regla de agrupar un modelo por línea y el límite de 1000 unidades.
El registro y su valoración se confirman en la misma transacción, con la idempotencia existente.

En la **ficha del activo → Valoración** se consulta precio, residual, cuota anual, acumulada y valor
neto antes de baja a una fecha de corte elegida. El corte predeterminado usa la fecha de Lima.
Los activos anteriores aparecen sin valoración: un importe desconocido nunca se trata como cero.
Una fecha de corte anterior al ingreso se rechaza para no mostrar un valor anterior a la adquisición.
Un usuario con permisos 301, 302 y 504 puede registrar su valoración inicial y completar una fecha
de uso pendiente. No puede sobrescribir una valoración ya registrada.

Después de aplicar la migración 42, las correcciones de una valoración existente se realizan desde
[Editar equipo](EDICION-DE-EQUIPOS.md), con versiones y registro íntegro de antes y después. El
endpoint de valoración inicial conserva su comportamiento restringido.

## Referencia entregada por UNID

Archivo: `CONTROL DE ACTIVOS Y DEPRECIACION DE  AL 31-12-2026-UNID.xlsx`,
hoja `CONTROL ACTIVO DETECTA IMAGENES`.

| Rubro | Cuenta | Tasa anual del Excel | Vida útil equivalente | Fuente |
| --- | --- | --- | --- | --- |
| Edificaciones e instalaciones | 332111 | 5% | 240 meses | O14:O23 |
| Maquinaria y equipos de explotación | 333111 | 10% | 120 meses | O27:O45 |
| Muebles y enseres | 335111 | 10% | 120 meses | O54:O74 |
| Equipos de cómputo | 336111 | 25% | 48 meses | O78:O92 |
| Otros equipos | 336911 | 10% | 120 meses | O96:O122 |

Terrenos (331111) se configura sin depreciación; el rubro del Excel no presenta cálculo de depreciación.
Vehículos y activos por recibir no tienen una tasa informada: no se les asigna una tasa inventada.
Una nueva política requiere sustento del contador y un cambio versionado del proyecto. No se importan bienes, compras ni
precios del libro al inventario. Las sillas de su fila 54 representan un conjunto de ocho unidades;
no se debe usar el importe del conjunto como precio individual.

El libro no deduce un valor residual en su fórmula: las políticas iniciales usan 0%, revisable mediante
un cambio del proyecto para nuevas valoraciones. Su hoja de asientos tiene referencias rotas en D16 y D22 y no se usa
como fuente de cálculo. El archivo original se conserva intacto.

## Fórmula y períodos

- Residual por unidad = precio × porcentaje residual / 100, redondeado a céntimos al registrar.
- Base depreciable = precio − residual.
- Cuota anual teórica = base depreciable × 12 / vida útil en meses.
- Acumulada = mínimo(base depreciable, base depreciable × meses reconocidos / vida útil en meses).
- Valor neto antes de baja = precio − acumulada.

La tasa equivalente es `1200 / vida útil en meses` (% anual). Los importes se calculan con
`BigDecimal`; se redondea la acumulada final a dos decimales, sin sumar cuotas redondeadas.
El valor nunca baja del residual. Cero es un precio permitido cuando se registra explícitamente.

**Convención mensual implementada:** se cuenta cada mes cerrado, incluido el mes de puesta en uso,
sin prorrateo diario. Un corte a mitad del mes incluye hasta el cierre anterior. El Excel escribe
manualmente los meses en Y; sus ejemplos reconocen noviembre y diciembre completos aun cuando
la actividad inicia en noviembre 6 o 15. GUI automatiza esa convención, en vez de copiar un “2” o
“12” fijo. Una fecha de uso pendiente o posterior al corte produce acumulada cero.

Ejemplos de control, al 31/12/2026:

- Cómputo: S/ 4420, 48 meses, uso 06/11/2026 → acumulada S/ 184.17, neto S/ 4235.83 (fila 78).
- Muebles: S/ 2301.42, 120 meses, uso 15/11/2026 → acumulada S/ 38.36, neto S/ 2263.06 (fila 54).

Un egreso definitivo confirmado detiene la acumulación en su fecha; traslados y mantenimientos
no la detienen. Después de una baja se muestra el último valor previo a ella, no un saldo contable
vigente. El módulo no genera asientos, impuestos, deterioros, revaluaciones ni cambios prospectivos
de estimación en unidades ya valoradas. Esas operaciones necesitan sus propios flujos auditados.

## Persistencia y controles

`ValoracionController → ValoracionService → IValoracionDAO / ValoracionDAO → procedimientos INV`.
`Depreciacion` contiene el cálculo puro. La política queda copiada en `INV.ACTIVO_VALORACION`,
incluidos nombre, cuenta, revisión, vida útil y residual; editar una política no modifica esas copias.
Las políticas usan revisión esperada para rechazar ediciones concurrentes. Las mutaciones generan
eventos en `AUD.EVENTO`. Se conservan permiso, alcance y validaciones también en SQL.

No existe un endpoint público para ejecutar SQL arbitrario. Las consultas están parametrizadas;
las escrituras exigen sesión y CSRF mediante la configuración de seguridad existente.
Si se usa una cuenta SQL de privilegios mínimos, necesita EXECUTE para consultar políticas,
consultar valoración e inicializar valoración; no necesita DML sobre sus tablas ni EXECUTE sobre
`INV.sp_PoliticaDepreciacionGuardar`. Ese procedimiento se reserva al mantenimiento controlado.

### Catálogo completo del Excel

`src/main/resources/accounting/unid-2026-accounts.json` conserva códigos, descripciones exactas,
rango de origen y SHA-256 del archivo revisado. `CuentaContableService` combina ese catálogo
versionado con las políticas existentes, sin insertar ni modificar valoraciones o políticas en SQL.
El nuevo GET `/api/accounting/accounts?page=0` requiere el permiso 1101, determina el actor desde
la sesión y devuelve como máximo diez filas. No publica operaciones de escritura.

Las seis políticas activas conservan sus IDs y condiciones. Vehículos (334111), comunicación
(336211), salud (336401) y construcciones en curso (339201) no tienen tasa informada en las
secciones revisadas: tasa, vida útil, residual y tratamiento quedan nulos, nunca cero o
"no depreciable" por defecto. No se ofrecen como políticas para valorar equipos.

La cuenta 339201 tiene dos etiquetas en el propio archivo: A154:B154 dice CONSTRUCCIONES EN
CURSO y D125 dice ACTIVOS POR RECIBIR. Se conserva la descripción del listado y la discrepancia
como nota, sin deducir un tratamiento.

Software (341211) sí tiene 25% en O139:O141. La sección es de amortización de intangibles:
sus encabezados AD136:AE137 se refieren a 2024 y AB139:AB141 reconoce el costo completo,
sin usar los meses ni la tasa mensual de Z139:Z141. Por eso se muestra **25% (referencia)**,
con vida útil/residual sin definir y sin activar una política de depreciación o amortización.
Hace falta confirmar el criterio contable y el período antes de implementar ese cálculo.

Activo diferido (371201), crédito fiscal (382901) y las cinco cuentas 391311, 391321, 391331,
391341 y 391351 se registran como referencias contables. No se convierten en categorías de
equipos ni reciben una tasa. El catálogo completo tiene 18 cuentas; la selección de valoración
sigue usando exclusivamente las seis políticas sustentadas.

### Paginación de tablas

Todos los listados de módulos usan diez registros por página. `ConsultaService` limita incluso
solicitudes antiguas con `size=50/100` a diez y calcula el desplazamiento con ese mismo tamaño,
evitando saltos entre páginas. Se pide una fila adicional solo para determinar `hasMore`.
Configuración, inventario, usuarios y los demás módulos comparten ese comportamiento.

Los detalles de ingresos (productos y unidades) y egresos se paginan visualmente de diez en diez
con navegación independiente. Conservan la respuesta completa para asociaciones, totales y
eventos. El árbol de ubicaciones y la selección de documentos siguen recorriendo todas las
páginas autorizadas; no se truncan los catálogos de los formularios. El panel de resumen ya
mostraba solo cinco movimientos recientes.

Verificaciones: comparación de las 18 cuentas con las celdas originales y de las tasas con O14,
O27, O54, O78, O96 y O139:O141; control de datos faltantes; API paginada sin duplicados;
peticiones antiguas limitadas; permisos y escritura bloqueada; detalles de ingreso/egreso con
23 unidades accesibles; pruebas de continuidad del árbol de ubicaciones. No se modifica el Excel.

## Migración y pruebas

Migración: `gui-backend/database/41-precio-depreciacion.sql`. Usar `sqlcmd -b -f 65001` indicando
la base destino. No ejecutar los scripts de instalación sobre una base existente.
El archivo usa una transacción y conserva las opciones ANSI/QUOTED_IDENTIFIER necesarias para
los índices filtrados. Puede reaplicarse sin reinicializar políticas ya configuradas.

Antes de aplicar, respaldar GUI_BP y GUI_BF; restaurar una copia y ejecutar allí la migración.
`database/tests/41-precio-depreciacion-test.sql` rechaza nombres que no comiencen por
`GUI_DEP_TEST_`. Prueba recepción, valoraciones por unidad, reintento, conservación histórica,
fecha pendiente, concurrencia, permiso de consulta y reversión de una recepción sin precio.

Las pruebas Java verifican los ejemplos del libro, residual, vida útil, meses cerrados, fechas,
salida definitiva, precisión y validación HTTP. La prueba opcional `ValoracionSqlTest` recibe
`-Dgui.sql.testUrl=...` y solo acepta una base `GUI_DEP_TEST_`: comprueba HTTP → servicio → SQL.
Las pruebas Angular verifican el formulario de recepción y la validación de precios y categorías.
