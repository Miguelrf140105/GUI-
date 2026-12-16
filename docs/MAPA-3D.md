# Mapa de ubicaciones

En **Ubicaciones → Mapa 3D**, selecciona un piso del edificio para abrir su vista superior. Los ambientes enlazados permiten consultar equipos y abrir la ficha existente. **Administrar ubicaciones** conserva el árbol y sus operaciones originales.

La distribución procede de la maqueta revisada de los ocho pisos. Es una aproximación: las mesas, sillas, bancos y caños son ilustrativos; los marcadores muestran equipos registrados, con posición referencial dentro del ambiente, sin coordenadas físicas medidas. Los ambientes sin correspondencia autorizada permanecen grises y no admiten consultas. El piso 8 no tiene ascensor.

## Contrato y seguridad

- Geometría local versionada en `gui-frontend/src/assets/maps/unid-building.v1.json`, sin identidades de base de datos ni inventario.
- Correspondencia exacta entre `locationCode` y el código canónico de una ubicación que devuelve la API para la sesión. Nunca se deducen IDs por nombres o posiciones.
- `GET /api/locations/{id}/assets?page=0`: exige permisos 501 y 301. El actor proviene de la sesión; el servidor valida nuevamente permisos y alcance por ubicación y activo. Cada página devuelve hasta diez equipos.
- Flujo: Angular → controlador → servicio Java → DAO parametrizado → `INV.CON_MAPA @LITIPSQL=1`.
- La vista del mapa consulta información; las operaciones de la ficha mantienen sus permisos existentes. Movimientos, estados y edición siguen sus módulos actuales.
- Al cambiar de sesión, ambiente o vista se cancelan las lecturas pendientes. Al desmontar el visor se liberan geometrías, materiales, texturas, observadores, eventos y controles.

## Instalación

En instalaciones existentes con migración 47, respaldar primero GUI_BP y ejecutar desde SQLCMD la migración `gui-backend/database/48-consulta-equipos-por-ubicacion.sql` sobre GUI_BP. Esta migración agrega una consulta; no altera tablas, códigos, activos ni políticas contables. El instalador de bases nuevas incluye también la migración 48.

Instalar las dependencias con `npm ci` y compilar usando los scripts habituales. Three.js se carga con el módulo diferido de ubicaciones y dibuja fuera de la zona de Angular, únicamente cuando cambia la escena. Si WebGL no está disponible, los selectores de piso y ambiente permiten seguir consultando los equipos. En celular, el panel de detalle se coloca debajo del plano.

Para ampliar el edificio, actualizar la geometría versionada y usar códigos canónicos existentes; una nueva malla no crea ubicaciones ni concede acceso. No agregar datos de inventario al archivo estático.
