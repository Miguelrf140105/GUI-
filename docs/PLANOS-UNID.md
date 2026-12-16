# Ubicaciones de UNID cargadas desde los planos

Carga ejecutada el 23 de octubre de 2026 en `GUI_BP`, SQL Server 2014 local. El frontend se abre en **http://localhost:4200/** desde VS Code y la API se inicia en IntelliJ, puerto 8080; ver [ejecución](EJECUCION.md).

## Resultado

Se incorporaron **246 ubicaciones nuevas**: **8 pisos y 238 ambientes/subambientes**. Con UNID y el almacén central preexistentes, la base contiene **248 ubicaciones**. Dos laboratorios rotulados «en proyección» quedan inactivos: 307 y 308 del piso 3. Los restantes registros se cargan activos como catálogo inicial basado en los planos; no certifica su uso u ocupación actual.

| Piso | Ambientes, sin contar el nodo del piso |
|---|---:|
| 1 | 56 |
| 2 | 36 |
| 3 | 31 |
| 4 | 29 |
| 5 | 30 |
| 6 | 26 |
| 7 | 16 |
| 8 | 14 |

La jerarquía es `UNID → Piso → Ambiente`. Los subambientes administrativos se sitúan debajo del área 109. Se incluyen aulas, laboratorios, oficinas, almacenes, salas, servicios higiénicos, espacios deportivos, circulación, escaleras y ambientes técnicos identificables.

Los números oficiales de ambiente se conservan en sus nombres: por ejemplo, `Aula 401`, `214 · Laboratorio de cómputo 01` y `801 · Laboratorio de química I`. Los códigos `SC-P04-401`, `SC-P02-214`, etc. son códigos internos de ubicación, distintos de sus IDs numéricos y de los códigos patrimoniales de los bienes. Los sufijos para espacios sin número se asignaron por función y posición; no son numeración oficial del plano. Se corrigieron solo erratas ortográficas evidentes al transcribir.

No se rellenan números de ambiente ausentes en los documentos. No se registran vacíos, proyecciones de techos ni vigas como habitaciones. El almacén central previo conserva ID 2 y su padre; no hay evidencia suficiente para asignarle un piso concreto. El almacén sin número del cuarto piso es un registro distinto.

## Fuentes y trazabilidad

Fuente principal: `C:\Users\user\Desktop\UNID\PLANOS\ARQUITECTURA\1P.pdf` a `8P.pdf`, láminas A-01 a A-08, fecha de los planos julio de 2026. Se extrajo también texto de CC, PEGAR EN MURO y RIESGO para contrastar denominaciones y evitar importar repetidamente las versiones del mismo piso.

En `docs/planos-unid/`:

- `ubicaciones.csv`: catálogo legible con código, nombre, piso, padre, tipo, estado y fuente.
- `ubicaciones.json`: manifiesto previo a la carga.
- `ubicaciones-importadas.json`: añade los IDs reales generados en SQL Server.
- `tipos.json`: correspondencia de tipos de espacio usados en la carga.
- `manifest.json`: archivos PDF leídos y sus páginas.

Cada fila del manifiesto identifica su PDF y su SHA-256. La importación llama a `INV.sp_Gestionar`, que conserva la validación de permisos y registra auditoría. Además quedan eventos por piso con la fuente y el hash. La inactivación inicial de los dos laboratorios en proyección queda auditada explícitamente.

## Seguridad y conservación

- Respaldo `COPY_ONLY` con `CHECKSUM` realizado antes de importar:
  `C:\Program Files\Microsoft SQL Server\MSSQL12.SQLEXPRESS\MSSQL\Backup\GUI_BP_antes_planos_20261023.bak`.
- Migración: `gui-backend/database/23-ubicaciones-planos-unid.sql`.
- Transacción, bloqueo compartido con la gestión de ubicaciones y reversión automática ante errores.
- Conciliación por código de carga y asociación por IDs; no se fuerza ningún valor `IDENTITY`.
- Repetir el script no inserta duplicados. Si un código existe con datos distintos, se aborta sin sobrescribir lo editado por el usuario.
- Se añadieron 13 tipos de espacio parametrizados faltantes; las relaciones usan sus IDs reales.
- El activo y su Kardex existentes se conservaron: 1 activo, 1 evento histórico. No se traslada ningún bien por cargar los ambientes. Tampoco se cambian usuarios, roles, proveedores, comprobantes o archivos.
- No fue necesario alterar tablas. La migración `24-ubicacion-estado.sql` añade `stateId` a la proyección de lectura de ubicaciones de `INV.sp_Listar`, para mostrar los ambientes inactivos; conserva los filtros y permisos existentes.

## Pantalla de ubicaciones

El árbol ahora carga todas las páginas autorizadas, en lugar de usar únicamente los primeros 50 registros de la tabla. Los pisos se pueden desplegar y contraer; editar es una acción separada. Una persona con alcance limitado puede ver su rama aunque su padre quede fuera de ese alcance. El backend sigue filtrando los registros autorizados. Las dos ubicaciones inactivas figuran en la gestión, pero el catálogo para asignar bienes solo devuelve ubicaciones activas.

La tabla conserva su paginación y su búsqueda dentro de la página actual. Para recorrer todos los ambientes, utilizar el árbol por pisos.

## Arranque local

```powershell
Set-Location 'C:\Users\user\Desktop\PROYECTOS\GUI'
# Alternativa al arranque GUI Local de IntelliJ: inicia el WAR en Tomcat externo.
.\scripts\Start-GUI.ps1 -StartTomcat
```

- Aplicación: `http://localhost:4200/ubicaciones`.
- Salud del backend: `http://localhost:8080/actuator/health`.
- Sesión local existente: usuario `admin` y la contraseña de prueba ya configurada.
- No ejecutar simultáneamente `GUI Local` de IntelliJ en 8080.
- Antes de cambiar al servidor de IntelliJ: `.\scripts\Stop-Tomcat.ps1`. Solo detiene el proceso Java de la instancia `.runtime/tomcat-base` de GUI; rechaza un servidor ajeno.
- Registros del arranque persistente: `.runtime/tomcat-managed.log`.

## Repetir en esta misma base

Ya está ejecutado. Para comprobar su idempotencia o reproducirlo después de restaurar el respaldo:

```powershell
sqlcmd -S 'lpc:.\SQLEXPRESS' -E -d GUI_BP -b -f 65001 -i '.\gui-backend\database\23-ubicaciones-planos-unid.sql'
```

En otro equipo revisar primero los IDs de la sede y de la cuenta de importación. No ejecutar los scripts de creación de bases sobre esta instalación existente.

## Verificación

Se compararon con SQL todos los nombres, códigos, padres y estados del manifiesto; no hay ciclos, huérfanos ni códigos duplicados. La repetición de la carga no crea filas adicionales. Las pruebas de Angular incluyen la carga paginada del árbol y el alcance parcial. La revisión funcional posterior confirmó por API las 248 ubicaciones y la navegación por páginas. La pantalla se abre en el frontend del puerto 4200.
