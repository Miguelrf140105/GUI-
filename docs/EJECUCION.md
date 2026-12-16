# Compilar y ejecutar por separado

## Backend: IntelliJ

1. Abrir `C:\Users\user\Desktop\PROYECTOS\GUI\gui-backend\pom.xml`.
2. Importar Maven y seleccionar **JDK 17**.
3. Para empaquetar: Maven → Lifecycle → **clean**, después **package**.
4. Para iniciar: seleccionar **GUI Local** y pulsar ▶.

Salida: `gui-backend/target/gui-api-0.1.0.war`. API: **http://localhost:8081/**. Salud: **http://localhost:8081/actuator/health**.

GUI Local incluye las dependencias provided y resuelve la DLL Windows y TLS desde `../.runtime`. Maven ya no lee `gui-frontend/dist`.

Si IntelliJ tenía abierta la versión anterior, usar **Reload All Maven Projects**. La antigua raíz de recursos Angular desaparecerá al reimportar. Se reconstruyó target para retirar los recursos estáticos anteriores.

## Frontend: VS Code

1. Abrir la carpeta `C:\Users\user\Desktop\PROYECTOS\GUI\gui-frontend`.
2. Abrir una terminal integrada nueva y ejecutar **npm start**.
3. Abrir **http://localhost:4200/**.
4. Para compilar: **npm run build** o **Ctrl+Shift+B**.

Salida: `gui-frontend/dist/gui`. El build Angular no ejecuta Maven ni copia recursos al backend. Las tareas disponibles son iniciar, compilar y pruebas. F5 con GUI Angular inicia la tarea del servidor antes de abrir Edge. Se usa Node 16 portable mediante el PATH configurado.

## Comunicación y cierre

El navegador usa el origen del frontend en 4200. Las llamadas a `/api` se redirigen a `127.0.0.1:8081` por `proxy.conf.json`. No se habilita CORS abierto ni se desactiva CSRF. La sesión se conserva por el proxy.

El backend no sirve /inventario, /login, index.html ni los recursos Angular. Las pantallas y QR se abren desde el frontend. Detener cada parte en su editor: cuadrado rojo en IntelliJ; Ctrl+C o Terminate Task en VS Code.

## Utilidades

Desde la carpeta GUI: `scripts/Build-Backend.ps1` compila Java y `scripts/Build-Frontend.ps1` compila Angular. `scripts/Start-Web.ps1` inicia solo el frontend. `scripts/Verify.ps1` verifica ambos de forma independiente.

`Iniciar GUI.cmd` comprueba ambos servidores y abre el frontend en 4200; no crea otra API. El WAR fuera de IntelliJ y Tomcat externo siguen disponibles como alternativas para servir únicamente el backend.

## Despliegue

npm start es el servidor de desarrollo. Para publicar se despliega dist/gui en un servidor web con fallback a index.html y proxy /api hacia el backend. El WAR se despliega por separado. Ese hosting de producción no se configura mediante la tarea local de VS Code.
