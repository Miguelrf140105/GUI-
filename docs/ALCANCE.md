# Alcance de la versión local

## Funciones

- Dashboard, inventario, proveedores, ingresos, documentos, movimientos, mantenimiento, ubicaciones, reportes, usuarios, roles, configuración y auditoría.
- Recepción por lotes con varias líneas, comprobantes compartidos y proveedor existente o nuevo; búsqueda exacta por RUC/identificación.
- Código correlativo por tipo de producto, QR individual e historial Kardex protegido.
- Características por tipo de producto, precio por unidad en soles y depreciación en línea recta mensual por categoría contable.
- Traslados con solicitud, autorización, despacho y recepción; permisos y alcance por ubicación.
- Adjuntos PDF, PNG y JPEG de hasta 10 MB, con validación de firma y SHA-256.
- 248 ubicaciones cargadas desde los planos: 246 activas y 2 inactivas.
- Fuentes tipográficas locales y frontend en 4200 y backend independiente en 8080.

## Verificación

La revisión funcional ejecutó las pruebas Java y Angular y 67 casos contra copias aisladas de SQL Server 2014. Incluyó recepciones, movimientos, adjuntos y permisos de un usuario restringido. Esas copias se retiraron al terminar; los registros de prueba no se incorporaron al inventario real.

`scripts/Verify.ps1` permite repetir la compilación y las pruebas automatizadas sin escribir registros de negocio en las bases locales. Los scripts SQL de pruebas se conservan para entornos aislados y no forman parte del arranque.

## Límites

La versión inicial usa sesiones y limitación de login por instancia. No incluye SSO, consulta SUNAT, análisis antimalware, trabajo sin conexión ni un despliegue público preparado. JNDI es opcional y requiere configuración de un contenedor.

Los casos probados no cubren todas las combinaciones de datos, navegadores o carga concurrente. El código conserva sus validaciones de negocio y sus protecciones transaccionales.
