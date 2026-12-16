# Grupos de Configuración

Los grupos se identifican por `SYST.PARAMETRO_TIPO.CODIGO_GRUPO`. La asociación de cada
parámetro se conserva mediante la FK `ID_PARAMETRO_TIPO`; no se deduce del nombre ni del
prefijo de `ID_PARAMETRO_VALOR`.

El catálogo actual contiene:

| Código de grupo | Nombre del catálogo |
| --- | --- |
| CATEGORIA_BIEN | Categorías de bienes |
| TIPO_ESPACIO | Tipos de espacio |
| TIPO_DOCUMENTO | Tipos de documento |

Estos valores se consultan desde SQL, sin duplicar la lista en Angular. La tabla y el selector
presentan el mismo código y nombre. `VALOR_CODIGO` sigue siendo el código del parámetro
individual, por ejemplo `COMPUTO`; no se confunde con el código de su grupo.

El ID 305 pertenece a `CATEGORIA_BIEN`, aunque existan documentos con IDs 301 a 304.
No renumerar registros ni cambiar asociaciones para intentar interpretar estos números.

`GET /api/configuration/groups` exige permiso 1101 y obtiene el actor desde la sesión.
`GET /api/modules/110?groupCode=CATEGORIA_BIEN&page=0&size=10` aplica la selección
antes de `OFFSET/FETCH`. Se vuelve a la primera página al cambiar de grupo. Las páginas
siguen mostrando como máximo diez filas. La búsqueda de texto conserva su alcance sobre
la página actual, indicado en su etiqueta.

Migración incremental: `43-configuracion-filtros-por-grupo.sql`, después de la 42. Agrega
únicamente los procedimientos de lectura `INV.sp_ConfiguracionGrupos` y
`INV.sp_ConfiguracionListar`. No cambia parámetros, políticas ni asociaciones. Ambos validan
el permiso vigente en SQL. La cuenta técnica mínima necesita EXECUTE sobre ellos; no
requiere conceder SELECT directo sobre las tablas. Está probada en la copia GUI_EDIT_TEST;
la aplicación a la base principal se coordina con las migraciones pendientes.

Comprobación en la copia: 19 categorías en páginas 10/9, 20 espacios en páginas 10/10 y
4 documentos en una página. Se reconciliaron los 43 IDs sin mezclas ni duplicados, se
rechazó un código inexistente y se denegó el acceso con la cuenta Limitado, incluso
enviando otro actor por query. El informe local es `.runtime/configuration-groups-report.json`.
