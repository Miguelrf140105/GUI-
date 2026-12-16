# Auditoría de código y verificación — 27/10/2026

## Alcance

Revisión de las capas de GUI sin cambiar la arquitectura: Angular independiente, controladores y servicios Spring, DAO con parámetros JDBC y reglas SQL Server 2014. Se revisaron los puntos de autorización, transacciones, adjuntos, serialización XML, refresco de pantallas, anulación de ingresos y presentación adaptable. Se excluyeron del análisis del código propio las dependencias instaladas y los archivos generados.

Esta revisión y las pruebas no constituyen una garantía de ausencia absoluta de errores. La navegación se comprobó con la sesión administradora; las restricciones de otros perfiles se verificaron mediante las pruebas existentes de permisos y SQL, sin crear cuentas reales.

## Correcciones realizadas

- Dashboard: limpiar el error de una carga anterior al actualizar. Antes podía seguir mostrándose después de una recuperación correcta.
- Dashboard sin activos: devolver un fondo CSS válido en lugar de un conic-gradient vacío.
- Móvil: campos de formulario y búsqueda a 16 px, incluyendo los controles propios del selector QR. Se mantiene el diseño de escritorio y el desplazamiento interno de tablas anchas.
- Advertencia de ingreso: sustituir la instrucción técnica de actualizar el backend por una indicación comprensible para el usuario.
- Comentarios sobre publicación de respuestas asíncronas, validación de anulaciones completas y límites transaccionales/seguridad de proveedores e ingresos.

## Pruebas y resultados

- Backend Maven: 143 pruebas, 0 fallos, 0 errores, 0 omitidas, con integración SQL habilitada. Incluye permisos exclusivos de administrador, ubicaciones, correlativos, anulación de ingresos, conservación de historia y movimientos por lote.
- Frontend ChromeHeadless: 145 pruebas correctas. Se añadieron tres regresiones: recuperación después de un error, respuesta antigua que llega tarde y dashboard sin activos.
- Compilación de producción Angular completada después del último ajuste de estilos.
- Navegación de escritorio a 1280 px: movimientos, ubicaciones, mantenimiento, proveedores, ingresos, documentos, reportes, usuarios, roles, configuración y auditoría. Sin alertas visibles en la inspección ni desbordamiento horizontal global.
- Navegación móvil y comprobación visual de dashboard, inventario, movimientos, selector QR y registro. Formulario a 360×800 y selector a 390×844: ventanas dentro de la pantalla, contenido desplazable y botones inferiores accesibles. Campos medidos del registro y búsqueda QR a 16 px. La vista móvil temporal se restauró al terminar.
- No se confirmó ninguna edición ni eliminación de registros reales en el navegador.

## Conservación de datos

Consulta final de solo lectura y comparación con huellas anteriores:

| Tabla | Filas | Huella CHECKSUM_AGG(BINARY_CHECKSUM(*)) |
| --- | ---: | ---: |
| INV.ACTIVO | 25 | -1679891225 |
| INV.UBICACION | 248 | 1019326442 |
| INV.KARDEX_MOVIMIENTO | 25 | -635364037 |
| INV.TERCERO | 2 | 974910815 |
| INV.MOVIMIENTO | 0 | NULL |

Las huellas coinciden con la comprobación previa. ING0001 e ING0002 siguen activos; el correlativo de ingresos permanece en 2. Las pruebas SQL usan transacciones revertidas; no se dejaron datos de prueba. Las huellas son una comprobación operativa, no un respaldo criptográfico.

## Guía para mantener el código

- Los botones aplican permisos de la sesión, pero la autorización definitiva se repite en backend/SQL. Nunca habilitar edición o eliminación para otros perfiles solo cambiando la vista.
- La anulación de un ingreso es atómica y lógica: conserva identificadores e historia. Una unidad con actividad posterior bloquea toda la anulación. No reutilizar códigos patrimoniales ni claves primarias.
- La generación de códigos y la concurrencia se resuelven en SQL; no calcular correlativos definitivos en el navegador.
- Las respuestas de refrescos antiguos no deben reemplazar una carga nueva. Los componentes deben invalidarlas al destruirse.
- Los servicios transaccionales coordinan operaciones; DAO y XML transportan el contrato, sin duplicar reglas de negocio.
- Los comentarios deben explicar decisiones, permisos, bloqueos e invariantes; evitar describir cada asignación trivial.

## Límites de la comprobación

La vista móvil se probó mediante tamaño de navegador, no en un teléfono físico. No se realizó un escaneo de cámara real, impresión física ni prueba de conectividad mediante túnel externo. No se ejecutó una auditoría externa de vulnerabilidades de dependencias ni una prueba de carga. Los cambios no requieren alterar tablas ni reiniciar el backend; Angular en desarrollo recarga automáticamente.
