# Egresos definitivos

## Uso

Egresos aparece junto a Ingresos y muestra donaciones entregadas y bajas definitivas cuya salida ya se confirmó. No incluye mantenimiento, traslados internos, solicitudes pendientes ni anulaciones de ingresos.

1. En Movimientos, solicita una donación entregada o baja definitiva. Puedes seleccionar varias unidades con el buscador o acumular sus QR.
2. Completa el motivo y, para donaciones, la institución destinataria.
3. Un administrador autoriza, despacha y pulsa **Confirmar salida**.
4. La operación aparece en Egresos con código **EGR0001**, **EGR0002**, etc.
5. Abre el detalle para consultar códigos individuales, serie, origen, motivo, fecha, quién autorizó y quién confirmó.
6. El administrador puede asociar un documento existente registrado en Documentos. Los adjuntos se consultan desde el detalle con el permiso de documentos.

Hay búsqueda por texto, filtro de tipo, fechas y exportación a Excel de los resultados filtrados de la página actual. El código se conserva como texto, las unidades y cantidad de documentos como números y la fecha como fecha de Excel.

## Lotes e historia

Cada unidad conserva su movimiento, código patrimonial, QR y Kardex. La nueva cabecera agrupa esos movimientos sin sustituirlos. Al completar la primera unidad de un lote se asigna su código EGR; las demás unidades del mismo lote se incorporan a esa cabecera al confirmar su salida. Mientras queden unidades pendientes se indica **Confirmación parcial**. El detalle solo muestra unidades ya confirmadas.

La baja usa el estado de negocio Dado de baja y la donación Donado a otra institución. Ningún activo ni evento histórico se elimina. Un egreso ejecutado no tiene botón de borrado: una salida real no se corrige ocultándola del historial. Una eventual reversión requiere una operación de negocio explícita.

El correlativo de Egresos se guarda en una fila transaccional independiente del ID interno. Los reintentos no duplican cabeceras. Las pruebas revertidas no consumen códigos de negocio.

## Permisos

| Acción | Regla |
| --- | --- |
| Consultar Egresos y su detalle | Permiso 1501 y alcance sobre el origen de todas las unidades del egreso |
| Asociar documentos | Administrador, permisos 1501/1502 y alcance completo |
| Autorizar salida definitiva | Administrador y permiso 403 |
| Despachar salida definitiva | Administrador y permiso 404 |
| Confirmar salida definitiva | Administrador y permiso 405 |
| Leer adjuntos | Permiso 701 y acceso al documento/egreso |
| Solicitar movimiento | Se conserva el permiso 402 y las validaciones existentes |

Los permisos 1501/1502 se asignan inicialmente al administrador. La consulta 1501 puede asignarse a otros perfiles según necesidad. El permiso 1502 es exclusivo del administrador incluso si se asigna por error a otro perfil. Estas restricciones se repiten en SQL; ocultar un botón no es la única protección.

Una salida deja al activo sin ubicación actual. Por eso el alcance de lectura de Egresos se comprueba con el origen registrado en el movimiento. No se concede acceso por conocer un ID.

## Arquitectura y despliegue

- Angular: módulo Egresos con carga diferida, reutiliza Listado, filtros y exportador; EgresoDetalle muestra unidades y documentos.
- Backend: EgresoController → EgresoService → IEgresoDAO/EgresoDAO → procedimientos SQL parametrizados.
- Listado 150: ConsultaService/ConsultaDAO, con comprobación de permiso en INV.sp_Egresos.
- MovimientoService conserva la clave de agrupación por unidad dentro de la transacción del lote.
- INV.sp_Gestionar crea la cabecera de egreso al confirmar una salida de tipo 4 o 7, en la misma transacción que el cambio de estado y el Kardex.
- Migración: database/36-egresos-definitivos.sql, compatible con SQL Server 2014, posterior a las migraciones 25–35. Añade estructuras, permisos, columnas de agrupación y consultas; no elimina registros.
- No modifica la separación entre IntelliJ y VS Code. La configuración de instalación nueva incluye la secuencia hasta 36; esa instalación no se ejecutó sobre las bases existentes.

La migración está aplicada en esta máquina y GUI Local se reinició para cargar los endpoints. No había movimientos previos que convertir; no se fabricaron egresos para los 25 activos actuales.

## Verificación del 27/10/2026

156 pruebas backend y 150 frontend correctas. Se cubrieron donación y baja por lote, salida individual, ausencia de egresos en mantenimiento, generación solo al confirmar, agrupación parcial/completa, permisos de los perfiles 2/3 en las tres etapas, detalle HTTP, documentos sin duplicados, alcance histórico, Excel y plantilla de detalle de solo lectura.

Las altas de integración se ejecutan dentro de transacciones revertidas. Se comparan huellas SHA-256 de las tablas antes y después para comprobar que no se conservaron fixtures ni cambios de negocio. Los IDENTITY internos pueden avanzar con un rollback; no se reutilizan ni se resetean.

Comprobación de navegador: apartado real abierto sin datos ficticios, filtros, estado vacío y menú. Comprobación adaptable en escritorio y en viewport de celular de 390 px; se corrigió el desbordamiento de los filtros de fecha. El detalle con unidades de prueba se verificó mediante SQL/API en transacción y plantilla renderizada con respuestas simuladas, sin publicar fixtures en la base real.
