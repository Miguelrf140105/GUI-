# GUI · Inventario UNID

Frontend y backend se compilan y ejecutan por separado, como en KSMM.

| Parte | Editor | Compilar | Ejecutar | Salida |
| --- | --- | --- | --- | --- |
| Backend | IntelliJ: `gui-backend/pom.xml` | Maven → Lifecycle → clean, package | ▶ GUI Local | `gui-backend/target/gui-api-0.1.0.war` |
| Frontend | VS Code: carpeta `gui-frontend` | `npm run build` o Ctrl+Shift+B | `npm start` o F5 | `gui-frontend/dist/gui` |

## Arrancar

1. Abrir `gui-backend/pom.xml` en IntelliJ, importar Maven y usar JDK 17.
2. Ejecutar **GUI Local**. La API escucha en http://localhost:8081/.
3. Abrir `gui-frontend` en VS Code y ejecutar **npm start** en una terminal integrada nueva.
4. Abrir **http://localhost:4200/**. También se puede usar F5 con **GUI Angular**.

La configuración de VS Code usa Node 16 portable. El proxy Angular envía `/api` al backend, conservando sesión y CSRF. El backend del 8080 ya no sirve las pantallas ni recursos Angular.

## Compilar y verificar

El build Java solo necesita el backend. El build Angular solo modifica `dist/gui`; no se copia al WAR. Detener el backend antes de limpiar y reconstruir su artefacto.

Desde PowerShell en GUI existen dos utilidades independientes: `scripts/Build-Backend.ps1` y `scripts/Build-Frontend.ps1`. `scripts/Verify.ps1` prueba ambos sin mezclar sus artefactos.

## Datos y carpetas

SQL Server 2014: instancia `.\SQLEXPRESS`, conexión `localhost:1444`, autenticación Windows. `GUI_BP` contiene inventario y `GUI_BF` adjuntos. Las bases ya existen; no ejecutar la instalación sobre ellas.

`.runtime` conserva Node 16, DLL SQL y configuración local; `scripts` contiene utilidades; `docs` contiene las [guías vigentes](docs/README.md). Ver [ejecución](docs/EJECUCION.md).

## Maqueta del edificio

El [mapa 3D integrado](docs/MAPA-3D.md) está en **Ubicaciones → Mapa 3D**. Permite explorar los ocho pisos y consultar los equipos autorizados de cada ambiente. Conserva la administración de ubicaciones y requiere la migración 48 en instalaciones existentes.

La [maqueta 3D de los ocho pisos](docs/prototipos/edificio-3d/README.md) se puede abrir desde `docs/prototipos/edificio-3d/index.html`. Es un prototipo independiente del inventario, con distribución y mobiliario aproximados.

Los respaldos de datos y las configuraciones privadas permanecen locales y están excluidos de Git.
