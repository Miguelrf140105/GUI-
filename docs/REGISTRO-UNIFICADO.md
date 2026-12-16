# Registrar bienes al inventario

Entrar a **Inventario → Registrar bienes**. La recepción reúne productos, origen, comprobantes y destino; no hay que crear un modelo en otro módulo antes de registrar sus unidades.

1. **Productos:** seleccionar tipo, nombre, marca/modelo, cantidad, precio por unidad en soles, categoría contable, fecha de puesta en uso opcional, series y características del tipo. Se puede reutilizar un modelo existente. Cada producto tiene su desplegable y la recepción admite varias líneas. La depreciación sigue la [política contable](PRECIO-Y-DEPRECIACION.md) elegida, independiente de la clasificación operativa.
2. **Origen:** elegir compra o donación recibida y fecha. Seleccionar proveedor/donante existente o consultar su RUC para reutilizarlo o completar uno nuevo. Un proveedor inactivo impide continuar.
3. **Comprobantes:** agregar tipo, serie/número y fecha, o asociar documentos del mismo emisor. Son opcionales y pueden respaldar varias líneas. No se solicitan montos.
4. **Destino:** elegir ubicación inicial; responsable y observaciones son opcionales.
5. **Revisión:** confirmar las cantidades. Cada unidad recibe código correlativo por tipo, token QR y evento inicial en Kardex al guardar.

Los desplegables conservan sus campos al cerrarse. Los botones Continuar y Listo validan antes de avanzar. El envío completo vuelve a validar y mantiene la misma clave de idempotencia al reintentar el mismo contenido.

Los contadores pertenecen al tipo, no a la marca/modelo. Si un tipo Laptop aún no tiene unidades, un lote de 24 puede recibir LAP-000001 a LAP-000024; el siguiente lote continúa el contador. El servidor asigna esos códigos.

## Consultar y adjuntar

Inventario permite buscar por ID, código o contenido del QR. La ficha muestra Kardex, información, características y adjuntos. Ingresos permite abrir el detalle de productos y comprobantes. Desde Documentos se pueden subir los PDF/fotos después de guardar la recepción.

La subida de un archivo es una operación independiente de la recepción: metadatos en GUI_BP y contenido binario en GUI_BF, confirmados juntos por el procedimiento de adjuntos.

## Implementación

`InventarioRegistroComponent → InventarioService` (Angular) envía JSON a `InventarioController → InventarioService → IInventarioDAO / InventarioDAO → INV.sp_InventarioRegistrar` (Java/SQL).

Java valida el conjunto y coordina la transacción; el DAO serializa XML parametrizado para SQL Server 2014. El SP verifica permisos, alcance, modelos, series y características, y confirma proveedor nuevo, documentos, recepción, unidades y Kardex de forma atómica.

Se exigen permisos 302 y 1402 para registrar; 1302 si se crea proveedor y 702 si se crean comprobantes. La lectura del QR requiere sesión y alcance autorizado.

La identidad visual de UNID se configura en `gui-frontend/src/environments/environment.ts` y `environment.prod.ts`. Las características permitidas se relacionan por IDs en `INV.FAMILIA_ESPECIFICACION`; no se infieren del nombre del tipo.
