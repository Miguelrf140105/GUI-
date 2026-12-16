# SQL Server 2014

La instalación actual usa `.\SQLEXPRESS`, conexión JDBC a `localhost:1444`, bases `GUI_BP` y `GUI_BF` y autenticación integrada de Windows. Las bases ya contienen datos; el arranque normal no las crea ni ejecuta scripts de instalación.

## Conexión local

**GUI Local** en `gui-backend/.run/GUI Local.run.xml` incluye la URL JDBC y deja usuario/contraseña SQL vacíos. El proceso carga la DLL Microsoft de `../.runtime/sqljdbc-auth` y la compatibilidad TLS local desde `../.runtime/local-tls.properties`.

Estas rutas relativas corresponden al proyecto backend abierto en IntelliJ. Los lanzadores reutilizan esa configuración. No editar la política global del JDK ni mover `.runtime` al limpiar archivos generados.

`application.properties` recibe `GUI_DB_URL`, `GUI_DB_USER` y `GUI_DB_PASSWORD` del entorno. Para una conexión distinta, configurar las variables del proceso Java. El perfil `jndi` usa `GUI_JNDI_NAME` en un contenedor que publique ese DataSource.

## Instalación nueva

Solo en una instancia sin las bases GUI:

```powershell
.\scripts\Install-Database.ps1 -Server '.\SQLEXPRESS'
```

El script verifica SQL Server 2014 o superior y se detiene si ya existe GUI_BP o GUI_BF. Aplica la secuencia definida en su lista; los archivos numerados de `gui-backend/database` incluyen también pruebas y migraciones históricas, por lo que no deben ejecutarse todos indiscriminadamente.

La cuenta runtime de mínimos permisos se configura según el bloque documentado en `database/04-security-and-files.sql`. El administrador inicial se crea mediante las variables de bootstrap solo en una instalación vacía; la instalación local ya tiene sus cuentas.

SQL Server recibe XML parametrizado, mientras que la API HTTP usa JSON. La compatibilidad se fija en nivel 120. Ambas bases deben permanecer en la misma instancia para la transacción local de adjuntos y necesitan respaldos coordinados.

Para una base con datos, consultar [MIGRACION](MIGRACION.md).
