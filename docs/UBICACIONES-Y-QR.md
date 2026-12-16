# Ubicaciones por niveles y consulta QR

## Elegir una ubicación

Los formularios de ingreso de bienes, traslado, ubicación superior y alcance de usuarios usan el mismo selector:

1. **Sede**: elegir UNID o la sede autorizada.
2. **Piso**: elegir el piso. Para el almacén central y otros espacios dependientes directamente de la sede, elegir **Sin piso asignado**.
3. **Ambiente / espacio**: buscar únicamente entre los espacios del piso elegido.
4. **Subambiente**: aparece si el ambiente contiene oficinas u otros espacios internos; por ejemplo, el área administrativa 109.

Cambiar un nivel borra los niveles inferiores. Para asignar directamente a una sede, un piso o un área, pulsar **Usar … como ubicación**. En usuarios, después pulsar **Agregar al alcance**; es posible añadir varias ubicaciones y quitar una asignación antes de guardar.

En **Ubicaciones**, la sección **Explorar por sede, piso y ambiente** filtra automáticamente el árbol al elegir una sede, piso o espacio. La tabla inferior mantiene su paginación independiente.

Se conservan los IDs existentes y las relaciones padre-hijo. No se renumeran pisos ni ambientes. Los catálogos para asignar bienes mantienen los filtros de permiso, alcance y estado activo del backend; los ambientes 307 y 308 en proyección siguen visibles en gestión, pero no se ofrecen como destinos activos.

## Abrir la ficha de un activo por QR

Entrar a **Inventario**, en `http://localhost:4200/inventario`. Arriba de la tabla está **Consultar activo por QR o código**.

- **Introducir QR**: pegar el contenido completo de la etiqueta o su token en el campo **ID, código o QR del activo** y pulsar **Abrir ficha**. También acepta ID numérico y código patrimonial, por ejemplo `MON-000001`.
- **Lector USB**: enfocar ese campo y escanear la etiqueta. Si el lector envía Enter, la ficha se consulta automáticamente.
- **Cámara**: pulsar **Escanear QR → Activar cámara** y autorizarla en el navegador. Al detectar una etiqueta se detiene la cámara y se consulta la ficha. Cerrar la ventana o pulsar **Detener cámara** también libera la cámara.
- **Teléfono**: la URL que contiene la etiqueta abre la ruta `/a/{token}`; requiere sesión y permisos. La dirección de la etiqueta debe ser accesible desde ese teléfono; `localhost` de la PC no identifica la PC desde otro dispositivo.

La cámara requiere un origen seguro: `localhost` sirve para la prueba en esta PC; para acceder desde otro equipo se necesita HTTPS. Si no hay cámara o no se autoriza, sigue disponible la introducción manual o el lector USB.

La decodificación usa `jsqr` 1.4.0, incluido en la compilación: las imágenes de cámara se procesan localmente y no se envían a un servicio externo. Solo el texto leído se consulta en la API habitual, que conserva la validación de permisos y alcance.

## Verificación realizada

- Selección en los ocho pisos y consulta de sus opciones en navegador.
- Área 109 y suboficina; almacén sin piso; limpieza del ambiente al cambiar piso.
- Destino jerárquico en ingreso y traslado; adición de un piso al alcance de un usuario sin guardar la cuenta.
- Filtro del árbol al piso 8: 1 nodo de piso y 14 espacios.
- Apertura de la ficha existente `MON-000001` mediante la URL de su QR.
- Prueba automatizada del decodificador con una imagen QR real generada localmente; pruebas de cierre/liberación de una cámara simulada.
- No se activó una cámara física durante la revisión. Esa comprobación requiere la cámara y el permiso del usuario.

Backend y frontend continúan separados: IntelliJ en 8080 y Angular en 4200.
