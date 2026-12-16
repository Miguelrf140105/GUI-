# Cómo leer el backend

El código de la aplicación está en src/main/java/pe/edu/gui. Se usa sangría de cuatro espacios, una declaración por línea y bloques con llaves para validaciones y bucles. Los comentarios explican reglas y contratos; los constructores que solo reciben dependencias no necesitan repetir lo que ya expresa su firma.

## Ejemplo: registrar una unidad

1. controller/InventarioController.registrar recibe el JSON de recepción, valida el DTO y obtiene el ID del usuario de la sesión. El navegador no elige el usuario ejecutor.
2. service/InventarioService.registrar valida proveedor, líneas, cantidades, series y especificaciones. La anotación Transactional delimita la operación de negocio.
3. interfaces/IInventarioDAO define lo que necesita el servicio, sin vincularlo al driver SQL.
4. dao/InventarioDAO.registrar envía el actor y el XML parametrizado a INV.sp_InventarioRegistrar. El XML es un contrato interno para SQL Server 2014; la API conserva JSON.
5. conexion/Conexion usa JdbcTemplate sobre el pool. No es necesario abrir y cerrar conexiones en cada controlador.
6. INV.sp_InventarioRegistrar valida permisos y alcance bajo bloqueo y confirma la recepción, sus documentos, modelos, unidades y Kardex. La segunda comprobación protege frente a peticiones concurrentes.

## Dónde ampliar una funcionalidad

- controller: rutas, DTO y respuestas HTTP.
- service: decisiones de negocio y coordinación transaccional.
- entity: reglas propias del activo, el ingreso o el movimiento.
- interfaces y dao: contratos y persistencia mediante SP parametrizados.
- security, config y filter: identidad, permisos y protección HTTP.
- exception: traducción de errores para el cliente.
- dto: forma del JSON y validaciones de campos.
- utils: políticas de archivo, contraseña y serialización XML.

Los mapas de algunos listados son proyecciones de lectura, no entidades JPA. La división por capas permite extender casos de uso y probarlos; no equivale a haber medido el sistema a gran escala.

## Mantener el formato

Desde la raíz de GUI en PowerShell:

```powershell
.\scripts\Format-Backend.ps1
```

Para comprobarlo sin modificar archivos:

```powershell
.\scripts\Format-Backend.ps1 -Check
```

El script incluye producción y pruebas Java, necesita JDK 17 y descarga la herramienta en .runtime la primera vez. No cambia los comentarios ni corta las cadenas SQL para ajustarlas al ancho. IntelliJ también puede reformatear con Ctrl+Alt+L; .editorconfig fija la sangría y evita nuevos imports con asterisco.
