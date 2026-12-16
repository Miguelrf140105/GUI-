# Fotos compartidas por producto

## Uso

Abrir Inventario → ficha de cualquier unidad → Fotos del producto.

El administrador puede añadir hasta cinco fotos JPEG, PNG o WebP de hasta 10 MB de entrada, elegir una principal y retirar una foto con confirmación. Los demás perfiles autorizados solo pueden consultarlas.

Las imágenes pertenecen al producto/modelo (ID_ITEM), no al tipo de producto ni a cada unidad. Las unidades del mismo producto comparten una única galería y portada, aunque se encuentren en ambientes distintos. Por ejemplo, los 24 microscopios del modelo actual compartirán las fotos que se añadan desde cualquiera de sus fichas.

El título y el código del activo siguen visibles antes de la galería. Los listados y buscadores reservan un recuadro fijo para la miniatura; cuando no hay foto muestran el mismo icono, sin cambiar los tamaños.

## Compresión y almacenamiento

- Backend Java 17: ImageIO con com.github.usefulness:webp-imageio:0.11.0, fijado en Maven.
- Se decodifican los píxeles, se corrige la orientación EXIF de JPEG y se vuelven a codificar como WebP. No se conserva el archivo original ni sus metadatos EXIF/GPS.
- Principal: lado mayor hasta 1280 px, como máximo 150 KiB (153600 bytes).
- Miniatura: lado mayor hasta 240 px, como máximo 30 KiB (30720 bytes).
- El compresor reduce calidad y, si hace falta, dimensiones hasta respetar esos límites. No amplía fotos pequeñas; preserva las proporciones y usa fondo blanco para transparencia.
- Se rechazan otros formatos, archivos ilegibles, más de 10 MB de entrada o dimensiones superiores a 12000 px / 40 millones de píxeles antes de decodificar el mapa completo.
- Los dos binarios comprimidos se guardan en GUI_BF.dbo.FOTO_PRODUCTO_BINARIO. La relación con el producto, tamaños, dimensiones, SHA-256, portada, autor y estado se guardan en GUI_BP.DOC.FOTO_PRODUCTO.
- Las listas solo transportan IDs. Las miniaturas se cargan bajo demanda; los binarios nunca se convierten a Base64 ni se incrustan en las respuestas del inventario.
- El mismo contenido comprimido no duplica una foto activa del producto. Las imágenes retiradas conservan sus registros y binarios en sus mismas tablas con estado lógico 2.
- No se requieren carpetas de fotos en el disco. Las copias de seguridad de GUI_BP y GUI_BF deben seguir siendo coordinadas.

Fuente del códec: https://github.com/usefulness/webp-imageio (lector/escritor ImageIO y binarios nativos incluidos para Windows, Linux y macOS). Para otra plataforma se debe comprobar el soporte nativo antes del despliegue.

## Arquitectura y permisos

ProductoFotoController → ProductoFotoService → IProductoFotoDAO / ProductoFotoDAO → procedimientos DOC.sp_ProductoFoto*. ProductImageCodec resuelve únicamente la validación y transformación de imagen.

La migración 37-fotos-productos.sql se aplica después de la 36. Crea tablas y procedimientos y añade productId/photoId a las proyecciones existentes, sin modificar productos, unidades ni Kardex. La instalación nueva ya incluye esta migración; no se ejecutó una reinstalación sobre las bases actuales.

El permiso 303 es exclusivo del administrador, incluso si se asigna accidentalmente a un rol distinto. La autorización se comprueba en HTTP y SQL. La lectura respeta permisos de inventario/catálogo y el alcance por ubicación; también admite el origen histórico de unidades egresadas cuando el usuario puede consultar ese egreso.

La lectura de un UUID no concede acceso. Cada petición, incluida una revalidación de caché, vuelve a comprobar autorización. La caché es privada y revalidable mediante ETag; una foto retirada no responde 304. Los cambios requieren CSRF y quedan en AUD.EVENTO. No generan ni alteran eventos del Kardex.

Con una cuenta SQL runtime de mínimos permisos, conceder SELECT e INSERT sobre GUI_BF.dbo.FOTO_PRODUCTO_BINARIO, además de los permisos existentes. Los procedimientos quedan cubiertos por EXECUTE sobre el esquema DOC. No se requieren permisos DELETE.

## Diseño adaptable

Los códigos del selector y los seleccionados usan cuadrículas y cifras de ancho uniforme. En la comprobación del navegador a 1280 px los 24 botones midieron 114×36 px; a 390 px midieron 130×44 px. Las tarjetas comparten márgenes internos y las imágenes usan object-fit: contain sin deformar ni recortar el producto.

## Verificación

169 pruebas backend y 155 frontend correctas; compilación Angular completada. Las pruebas nuevas comprueban compresión WebP real, miniaturas, límites, orientación, rechazo de imágenes falsas, fotos compartidas, deduplicación, portada, retiro lógico, cupo, permisos, CSRF, alcance, caché y respuestas asíncronas antiguas.

Las pruebas de integración crean productos, unidades, usuarios y fotografías desechables dentro de transacciones revertidas. Se comparan huellas de las tablas antes y después. No se añadieron fotos a los productos reales: las dos tablas de fotos quedaron vacías.

Los 25 activos, 248 ubicaciones, 25 eventos de Kardex y 2 proveedores mantienen las huellas de la revisión anterior. La única cuenta persistida es el nuevo administrador solicitado por el usuario; sus credenciales no se guardan en el código ni en esta documentación.
