# Recuperación de contraseña y papelera de activos

## Activar el remitente Gmail

Remitente elegido: unidsistemas89@gmail.com.

1. Iniciar sesión personalmente en esa cuenta de Google.
2. Activar la verificación en dos pasos.
3. Abrir https://myaccount.google.com/apppasswords y crear una contraseña de aplicación llamada GUI.
4. En PowerShell ejecutar el script local scripts/Configurar-Correo.ps1. Introducir ahí la contraseña de aplicación de 16 caracteres; no la contraseña habitual de Gmail.
5. Reiniciar GUI Local en IntelliJ.

Guía oficial de Google: https://support.google.com/accounts/answer/185833?hl=es. Las contraseñas de aplicación requieren verificación en dos pasos y pueden no estar disponibles en cuentas con determinadas restricciones. Si se cambia la contraseña principal de Google, Google revoca las contraseñas de aplicación y debe generarse una nueva.

El script no imprime la credencial ni la pasa por la línea de comandos. La guarda junto a una clave HMAC aleatoria en .runtime/mail-local.properties, un archivo local excluido de Git. No compartir ni adjuntar ese archivo. GUI Local ya carga ese archivo al arrancar; no hace falta editar las clases Java ni subir claves al repositorio.

La configuración usa smtp.gmail.com:587, autenticación y STARTTLS obligatorio, con tiempos de espera limitados. No hace falta activar POP/IMAP para enviar estos mensajes. El correo real permanece deshabilitado hasta configurar la credencial; las pruebas no han enviado mensajes reales.

## Flujo del usuario

Desde el login: ¿Olvidaste tu contraseña? → correo registrado → código recibido → nueva contraseña y confirmación.

El código tiene ocho cifras, dura diez minutos y admite cinco intentos. Un reenvío invalida los anteriores. Se limita el reenvío a una vez por minuto y cinco solicitudes por cuenta y hora, además de diez peticiones por IP y ruta cada cinco minutos.

La respuesta de solicitud es uniforme para correos existentes, desconocidos o temporalmente limitados. No confirma públicamente si una cuenta existe. La UI conserva ceros iniciales del código y exige una nueva contraseña de al menos 14 caracteres.

Cambiar la contraseña incrementa VERSION_CLAVE, consume todos los códigos pendientes e invalida sesiones anteriores en la siguiente petición, comprobada en el servidor. Los cambios administrativos de contraseña también incrementan esa versión; cualquier edición administrativa de una cuenta invalida sus códigos pendientes.

## Persistencia y seguridad

PasswordResetController → PasswordResetService → IPasswordResetDAO / PasswordResetDAO → SEC.sp_Recuperacion*.

La base almacena únicamente el HMAC-SHA256 del código asociado a un UUID, sus intentos, expiración y estado. La clave HMAC se mantiene fuera de la base. Si no se configura una clave persistente, se genera en memoria al arrancar y los códigos previos dejan de servir al reiniciar.

Las solicitudes válidas publican un evento transaccional. El envío SMTP ocurre después del commit en un ejecutor asíncrono, para no incluir la latencia del envío en la respuesta pública. Los errores de envío no escriben códigos ni credenciales en los logs.

Los intentos fallidos se confirman dentro de su procedimiento y no se revierten al devolver un error al cliente. La comprobación/consumo final se hace bajo bloqueos; un código consumido no puede cambiar la contraseña otra vez. Las contraseñas se guardan con BCrypt, nunca en texto plano. Los endpoints públicos de recuperación conservan CSRF y las escrituras del inventario siguen protegidas.

Migración 39 posterior a la 38. No modifica contraseñas existentes; VERSION_CLAVE comienza en cero.

## Papelera de Inventario

La acción aparece en cada fila solo para Administrador con permiso 304. Presenta confirmación con el nombre y código de la unidad.

POST /api/assets/{id}/delete → ActivoService → IActivoDAO/ActivoDAO → INV.sp_ActivoEliminar.

El procedimiento repite la comprobación de administrador y alcance y bloquea el borrado si hay movimientos, mantenimiento, estado incompatible o historial posterior al ingreso inicial. Al confirmar, cambia el estado del registro a 2; conserva ID, código, QR, producto, ingreso y relaciones. Agrega un evento inmutable de anulación del registro del activo y su auditoría. No reutiliza correlativos.

La anulación de un registro no representa una baja definitiva o donación física: esas salidas continúan en Movimientos/Egresos. El tipo interno de anulación no se ofrece ni se admite como movimiento manual.

## Verificación

185 pruebas backend y 163 frontend correctas. La integración usa exclusivamente cuentas y activos temporales dentro de transacciones revertidas; compara huellas antes y después. Incluye código válido, caducidad, cinco fallos, reenvíos, uso único, contraseña débil, login con contraseña nueva, sesiones antiguas rechazadas, CSRF, correo construido sin red y borrado lógico con bloqueos/perfiles.

GUI Local quedó arrancado con la versión actualizada. En navegador se comprobaron el enlace de recuperación, el estado de correo no configurado, la vista móvil y la confirmación/cancelación de la papelera. La confirmación de borrado real se probó mediante SQL/API en transacción, no eliminando unidades reales desde la interfaz.

El envío real a través de Gmail queda pendiente de introducir la contraseña de aplicación. No se envió ningún código a correos reales y no se cambió ninguna contraseña real durante la comprobación.


## Correo único y endurecimiento (27/10/2026)

La migración `40-correo-unico-seguro.sql` mantiene un correo por cuenta, incluyendo cuentas inactivas. Conserva la restricción UNIQUE original sin distinguir mayúsculas, normaliza espacios externos y mayúsculas en el SP de guardado y comprueba duplicados bajo el bloqueo de seguridad. Una restricción CHECK impide eludir la normalización mediante escrituras directas. Ante inconsistencias previas, la migración se detiene sin modificar registros. No se fusionan cuentas ni se reutilizan correos automáticamente. No se reinterpretan alias de los proveedores de correo.

El remitente único debe coincidir con el usuario SMTP configurado. El cliente no puede elegir un remitente: el destinatario se obtiene del usuario activo consultado en SQL. Se rechazan listas de destinatarios e inyección de cabeceras. STARTTLS es obligatorio; se valida el nombre del certificado y se permiten únicamente TLS 1.2/1.3 para SMTP, incluso si la JVM utiliza compatibilidad para el SQL Server local. Se aplica la propiedad recomendada por Spring: https://spring.io/security/cve-2026-40992/ .

Los eventos de correo ocultan código y destinatario en su representación textual. El envío no registra cuerpos, credenciales ni excepciones con contenido privado. Se ocultan detalles internos en errores HTTP y se desactiva la depuración del transporte de correo. Se mantienen CSRF, límites de intentos, caducidad, código de un solo uso y revocación de sesiones.

`Configurar-Correo.ps1` ahora restringe el archivo local antes de escribir secretos: solo la cuenta actual de Windows y SYSTEM tienen acceso explícito, sin permisos heredados. Se aplicó la misma ACL al archivo existente sin leer ni reemplazar su contraseña. `.runtime/` sigue fuera del control de versiones. Un administrador del equipo conserva la capacidad propia del sistema operativo de tomar posesión; esto no sustituye la seguridad del equipo ni el cifrado del disco.

Verificación final: 191 pruebas backend correctas, todas las pruebas SQL temporales revertidas. Incluyen duplicados con mayúsculas, cuentas inactivas, espacios en escritura directa, normalización por SP, respuesta administrativa clara, destinatarios múltiples e inyección de cabeceras rechazados, y contenido del evento oculto. Las 163 pruebas frontend de la revisión anterior siguen siendo la referencia: no hubo cambios frontend en este ajuste.

Gmail aceptó una conexión autenticada real con STARTTLS, nombre de certificado verificado y TLS moderno, sin enviar mensajes. GUI Local fue reiniciado desde IntelliJ y `/api/auth/recovery/status` devuelve `available: true`. La entrega real de un correo completo no forma parte de esta comprobación. Los 25 activos, 248 ubicaciones, 25 eventos Kardex y 2 proveedores mantienen las mismas huellas. No se alteraron contraseñas reales, no quedaron cuentas temporales y se conservó la solicitud real de recuperación que ya existía antes de esta revisión.

Pendiente de infraestructura: el SQL Server 2014 local sigue negociando TLS 1.0 con el controlador. Este ajuste no actualiza ni reinicia SQL Server. Antes de trasladar la base a una red o exponerla, debe actualizarse y configurarse para TLS 1.2; la excepción de compatibilidad local no se utiliza para Gmail.
