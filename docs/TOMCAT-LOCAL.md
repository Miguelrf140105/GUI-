# Backend en Tomcat externo

GUI Local en IntelliJ es el modo habitual. Como alternativa, el WAR del backend puede desplegarse en Tomcat 10.1 con Java 17; el frontend continúa separado.

Desde PowerShell en la carpeta general GUI:

```powershell
.\scripts\Build-Backend.ps1
.\scripts\Prepare-Tomcat.ps1
.\scripts\Start-Tomcat.ps1 -LocalWindowsAuth
```

El lanzador copia el WAR como `.runtime/tomcat-base/webapps/ROOT.war`. La API usa 8080. No iniciar GUI Local simultáneamente en ese puerto. Las variables locales se reutilizan desde `gui-backend/.run/GUI Local.run.xml`.

Iniciar el frontend desde VS Code con npm start y abrir **http://localhost:4200/**. El WAR no incluye Angular.

Para detener exclusivamente el Tomcat propio de GUI: `scripts/Stop-Tomcat.ps1`. Prepare-Tomcat reutiliza la distribución existente o descarga y comprueba SHA-512. No modifica otros contenedores.
