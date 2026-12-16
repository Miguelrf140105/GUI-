# Avisos de GUI

Errores, advertencias, confirmaciones de guardado e información se presentan en un único
contenedor fijo arriba a la derecha, también en login y sobre las ventanas de edición.
Cada aviso se retira a los cinco segundos; puede cerrarse antes con su botón. Repetir un mensaje
no prolonga ese plazo. Se muestran hasta cuatro avisos a la vez, con ancho adaptable al móvil.

`NotificationService` administra los mensajes y sus temporizadores independientes.
`NotificationsComponent` es el único contenedor, instalado en la raíz de la aplicación.
`NotificationDirective` conecta los estados locales existentes mediante `[guiNotify]` y `tone`.
`AplicacionService` envía los resultados globales; las escrituras fallidas del transporte HTTP
también notifican sin duplicarse con el formulario que captura el error.

Las validaciones mantienen `aria-invalid` en los campos y envían la explicación al mismo
contenedor, sin repetirla con cada tecla. Un nuevo intento de envío o salida del campo permite
recordar el aviso. Se conservan los indicadores de carga y los controles de confirmación de
acciones; no se convierten en avisos temporales.

Los textos de negocio conservan la información necesaria para corregir el problema.
La capa de presentación sustituye detalles técnicos de SQL, JDBC o formatos HTTP por un texto
breve. Las notificaciones usan texto interpolado, sin interpretar HTML, y no leen contraseñas
ni contenido de los campos.

Verificación: pruebas de cinco segundos, avisos simultáneos, mensajes repetidos, cierre manual,
tratamiento de textos técnicos y formularios afectados. Comprobación en navegador de posición
fija a 20 px del borde superior y derecho. No requiere cambios en la base de datos.
