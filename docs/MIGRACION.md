# Actualizar una base existente

`GUI_BP` y `GUI_BF` ya están instaladas en este equipo. **No ejecutar los scripts de creación ni los datos iniciales sobre ellas.** Compilar o ejecutar GUI no reinstala la base.

Los SQL de `gui-backend/database` son parte del contrato versionado de Java con SQL Server 2014. Los archivos de pruebas comprueban invariantes en copias aisladas y no son migraciones de producción.

Para aplicar cambios futuros de esquema o procedimientos:

1. Respaldar ambas bases de forma coordinada y restaurar una copia aislada.
2. Comparar las definiciones existentes con los scripts y determinar qué migraciones faltan. El número de archivo no acredita por sí solo que ya se haya aplicado.
3. Revisar la secuencia y preservar IDs, contadores, QR, vínculos documentales, Kardex y auditoría.
4. Probar primero las migraciones y operaciones de negocio en la copia.
5. Aplicar únicamente las migraciones revisadas al entorno de destino y verificar la versión de la aplicación.

La instalación nueva está descrita por la lista de `scripts/Install-Database.ps1`. La importación de ubicaciones de UNID se documenta por separado en [PLANOS-UNID](PLANOS-UNID.md); no es necesario repetirla.

Cambiar nombres de bases requiere revisar también las referencias calificadas a GUI_BF en los procedimientos de adjuntos. Cambiar solo `GUI_DB_URL` no reescribe esas referencias.
