package pe.edu.gui.dao;

import static org.junit.jupiter.api.Assertions.*;

import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import org.springframework.dao.DataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.transaction.support.TransactionTemplate;

import pe.edu.gui.conexion.Conexion;

import java.util.List;
import java.util.Map;

import javax.sql.DataSource;

/**
 * Regresión real de los contratos CON_/SQL_. Solo admite una copia GUI_EDIT_TEST_; las escrituras
 * de prueba se revierten junto con sus eventos de auditoría.
 */
@EnabledIfSystemProperty(
        named = "gui.edit.testUrl",
        matches = ".*databaseName=GUI_EDIT_TEST_[^;]+;.*")
class SqlArchitectureSqlTest {
    /** Instala la referencia previa solo en la copia autorizada por la condición de clase. */
    @BeforeAll
    static void prepararReferenciaIndependiente() throws Exception {
        try (var resource =
                SqlArchitectureSqlTest.class.getResourceAsStream("/sql/47-listado-anterior.sql")) {
            String baseline =
                    new String(
                            java.util.Objects.requireNonNull(resource).readAllBytes(),
                            java.nio.charset.StandardCharsets.UTF_8);
            try (var connection =
                            new DriverManagerDataSource(System.getProperty("gui.edit.testUrl"))
                                    .getConnection();
                    var statement = connection.createStatement()) {
                statement.execute("SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;");
                statement.execute(
                        "IF OBJECT_ID(N'INV.test47ListadoAnterior',N'P') IS NULL EXEC(N'CREATE PROCEDURE INV.test47ListadoAnterior AS RETURN;');");
                statement.execute(baseline);
            }
        }
    }

    private JdbcTemplate jdbc() {
        return new JdbcTemplate(
                new DriverManagerDataSource(System.getProperty("gui.edit.testUrl")));
    }

    /** Contrasta filas y tipos JDBC con los SP internos, incluidos filtros y paginación. */
    @Test
    void consultasConservanProyeccionesYAlcance() {
        var jdbc = jdbc();
        var dao = new ConsultaDAO(new Conexion(jdbc));
        for (int actor : List.of(1, 1027, 1028)) {
            for (int module : List.of(10, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140)) {
                // Referencia independiente conservada ANTES de migrar la copia.
                List<Map<String, Object>> expected;
                try {
                    expected =
                            jdbc.queryForList(
                                    "EXEC INV.test47ListadoAnterior @LIUSUARI=?,@LITIPSQL=?,@LIOFFSET=0,@LITOMAR=11",
                                    actor,
                                    module);
                } catch (DataAccessException denied) {
                    var actual =
                            assertThrows(
                                    DataAccessException.class,
                                    () -> dao.listar(actor, module, 0, 11),
                                    "actor="
                                            + actor
                                            + ", módulo="
                                            + module
                                            + ", referencia="
                                            + denied.getMostSpecificCause().getMessage());
                    assertEquals(
                            ((java.sql.SQLException) denied.getMostSpecificCause()).getErrorCode(),
                            ((java.sql.SQLException) actual.getMostSpecificCause()).getErrorCode());
                    continue;
                }
                assertEquals(expected, dao.listar(actor, module, 0, 11), "Módulo " + module);
            }
            for (int type = 1; type <= 13; type++) {
                sameResultOrError(
                        jdbc,
                        "EXEC INV.sp_Lookup ?,?",
                        "EXEC INV.CON_CATALOGO @LIUSUARI=?,@LITIPSQL=?",
                        actor,
                        type);
            }
            for (int view : List.of(1, 2)) {
                sameResultOrError(
                        jdbc,
                        "EXEC INV.sp_Dashboard ?,?",
                        "EXEC INV.CON_RESUMEN @LIUSUARI=?,@LITIPSQL=?",
                        actor,
                        view);
            }
        }
        assertEquals(
                jdbc.queryForList("EXEC INV.sp_ConfiguracionGrupos 1"), dao.gruposConfiguracion(1));
        for (String code : List.of("CATEGORIA_BIEN", "TIPO_ESPACIO", "TIPO_DOCUMENTO")) {
            for (int offset : List.of(0, 10, 20)) {
                assertEquals(
                        jdbc.queryForList("EXEC INV.sp_ConfiguracionListar 1,?,?,11", code, offset),
                        dao.listarConfiguracion(1, code, offset, 11));
            }
        }
        sameResultOrError(
                jdbc,
                "EXEC SEC.sp_UsuarioAsignaciones ?,?,1",
                "EXEC SEC.CON_USUARIO @LITIPSQL=4,@LIUSUARI=?,@LIIDREGI=?,@LITIPCON=1",
                1,
                1027);
        sameResultOrError(
                jdbc,
                "EXEC SEC.sp_UsuarioAsignaciones ?,?,2",
                "EXEC SEC.CON_USUARIO @LITIPSQL=4,@LIUSUARI=?,@LIIDREGI=?,@LITIPCON=2",
                1,
                1027);
        sameResultOrError(
                jdbc,
                "EXEC SEC.sp_Login ?",
                "EXEC SEC.CON_USUARIO @LITIPSQL=2,@LSUSUARI=?",
                "admin.gui");
        sameResultOrError(
                jdbc,
                "EXEC INV.sp_Egresos @usuario=?,@vista=1,@offset=0,@take=11",
                "EXEC INV.CON_EGRESO @LIUSUARI=?,@LITIPSQL=1,@LIOFFSET=0,@LITOMAR=11",
                1);
        assertFalse(dao.listar(1, 30, 0, 11).isEmpty());
    }

    /** Una operación desconocida o un actor ausente se rechaza antes de tocar datos. */
    @Test
    void rechazaTiposInvalidosYConservaPermisosDeEdicion() {
        var jdbc = jdbc();
        var names =
                jdbc.queryForList(
                        "SELECT QUOTENAME(s.name)+'.'+QUOTENAME(p.name) name "
                                + "FROM sys.procedures p JOIN sys.schemas s ON s.schema_id=p.schema_id "
                                + "WHERE p.name LIKE 'CON[_]%' OR p.name LIKE 'SQL[_]%'",
                        String.class);
        assertEquals(39, names.size());
        for (String name : names) {
            // Los nombres proceden del catálogo de esta copia y se delimitan en SQL Server.
            assertThrows(
                    DataAccessException.class,
                    () -> jdbc.queryForList("EXEC " + name + " @LITIPSQL=-1"));
            assertThrows(
                    DataAccessException.class,
                    () -> jdbc.queryForList("EXEC " + name + " @LITIPSQL=NULL"));
        }
        assertThrows(
                DataAccessException.class,
                () ->
                        jdbc.queryForList(
                                "EXEC INV.CON_ACTIVO @LITIPSQL=5,@LIUSUARI=NULL,@LIACTIVO=1"));
        for (int actor : List.of(1027, 1028)) {
            assertThrows(
                    DataAccessException.class,
                    () ->
                            jdbc.update(
                                    "EXEC INV.SQL_ACTIVO @LITIPSQL=3,@LIUSUARI=?,@LIACTIVO=1",
                                    actor));
            assertThrows(
                    DataAccessException.class,
                    () ->
                            jdbc.update(
                                    "EXEC INV.SQL_ACTIVO @LITIPSQL=2,@LIUSUARI=?,@LIACTIVO=1,@LXDATOSX=N'<request/>'",
                                    actor));
        }
    }

    /** El adaptador no confirma la transacción del servicio ni cambia los identificadores. */
    @Test
    void cambioDeNombreEsAtomicoYConservaIdentidad() {
        var jdbc = jdbc();
        var before =
                jdbc.queryForMap(
                        "SELECT ID_ACTIVO,CODIGO_PATRIMONIAL,ID_UBICACION_ACTUAL,"
                                + "ESTADO_REGISTRO,NOMBRE_PRODUCTO FROM INV.ACTIVO WHERE ID_ACTIVO=1");
        DataSource dataSource = jdbc.getDataSource();
        new TransactionTemplate(new DataSourceTransactionManager(dataSource))
                .executeWithoutResult(
                        status -> {
                            try {
                                var rows =
                                        jdbc.queryForList(
                                                "EXEC INV.SQL_ACTIVO @LITIPSQL=4,@LIUSUARI=1,@LIACTIVO=1,@LSNOMBRE=?,@LSANTERI=?",
                                                "Equipo de prueba transaccional",
                                                before.get("NOMBRE_PRODUCTO"));
                                assertFalse(rows.isEmpty());
                                assertTrue(
                                        jdbc.queryForObject("SELECT @@TRANCOUNT", Integer.class)
                                                > 0);
                                var after =
                                        jdbc.queryForMap(
                                                "SELECT ID_ACTIVO,CODIGO_PATRIMONIAL,ID_UBICACION_ACTUAL,"
                                                        + "ESTADO_REGISTRO,NOMBRE_PRODUCTO FROM INV.ACTIVO WHERE ID_ACTIVO=1");
                                for (String key :
                                        List.of(
                                                "ID_ACTIVO",
                                                "CODIGO_PATRIMONIAL",
                                                "ID_UBICACION_ACTUAL",
                                                "ESTADO_REGISTRO")) {
                                    assertEquals(before.get(key), after.get(key));
                                }
                                assertEquals(
                                        "Equipo de prueba transaccional",
                                        after.get("NOMBRE_PRODUCTO"));
                            } finally {
                                status.setRollbackOnly();
                            }
                        });
        assertEquals(
                before,
                jdbc.queryForMap(
                        "SELECT ID_ACTIVO,CODIGO_PATRIMONIAL,ID_UBICACION_ACTUAL,"
                                + "ESTADO_REGISTRO,NOMBRE_PRODUCTO FROM INV.ACTIVO WHERE ID_ACTIVO=1"));
    }

    /** El modelo conserva PK en todas las tablas y FK habilitadas y comprobadas. */
    @Test
    void tablasMantienenClavesYRelacionesValidadas() {
        var jdbc = jdbc();
        assertEquals(
                0,
                jdbc.queryForObject(
                        "SELECT COUNT(*) FROM sys.tables t WHERE NOT EXISTS "
                                + "(SELECT 1 FROM sys.indexes i WHERE i.object_id=t.object_id AND i.is_primary_key=1)",
                        Integer.class));
        assertEquals(
                0,
                jdbc.queryForObject(
                        "SELECT COUNT(*) FROM sys.foreign_keys "
                                + "WHERE is_disabled=1 OR is_not_trusted=1",
                        Integer.class));
    }

    /** Evita volver a publicar contratos que solo delegan en los SP antiguos. */
    @Test
    void contratosContienenLaImplementacionYLosNombresAnterioresSoloAdaptan() {
        var jdbc = jdbc();
        var definitions =
                jdbc.queryForList(
                        "SELECT s.name+'.'+p.name name,OBJECT_DEFINITION(p.object_id) definition "
                                + "FROM sys.procedures p JOIN sys.schemas s ON s.schema_id=p.schema_id "
                                + "WHERE p.name LIKE 'CON[_]%' OR p.name LIKE 'SQL[_]%'");
        assertEquals(39, definitions.size());
        for (var row : definitions) {
            String definition = row.get("definition").toString();
            if (List.of("INV.CON_LISTADO", "INV.SQL_REGISTRO").contains(row.get("name"))) {
                assertFalse(
                        java.util.regex.Pattern.compile(
                                        "\\b(INSERT|UPDATE|DELETE)\\s+",
                                        java.util.regex.Pattern.CASE_INSENSITIVE)
                                .matcher(definition)
                                .find());
                continue; // Los dos despachadores retirados son adaptadores explícitos.
            }
            assertFalse(definition.contains("INV.SQL_REGISTRO"), row.get("name").toString());
            assertFalse(definition.contains("INV.CON_LISTADO"), row.get("name").toString());
            // Cada implementación consulta tablas o escribe; no basta un EXEC al nombre antiguo.
            assertTrue(
                    java.util.regex.Pattern.compile(
                                    "\\b(SELECT|INSERT|UPDATE|DELETE)\\b",
                                    java.util.regex.Pattern.CASE_INSENSITIVE)
                            .matcher(definition)
                            .find(),
                    row.get("name").toString());
        }
        String active =
                jdbc.queryForObject(
                        "SELECT OBJECT_DEFINITION(OBJECT_ID('INV.SQL_ACTIVO'))", String.class);
        var update =
                java.util.regex.Pattern.compile(
                        "\\bUPDATE\\s+INV\\.ACTIVO\\b", java.util.regex.Pattern.CASE_INSENSITIVE);
        assertTrue(update.matcher(active).find());
        assertFalse(
                java.util.regex.Pattern.compile(
                                "\\bEXEC(?:UTE)?\\s+INV\\.sp_ActivoEditar\\b",
                                java.util.regex.Pattern.CASE_INSENSITIVE)
                        .matcher(active)
                        .find());
        String legacy =
                jdbc.queryForObject(
                        "SELECT OBJECT_DEFINITION(OBJECT_ID('INV.sp_ActivoEditar'))", String.class);
        assertTrue(legacy.contains("INV.SQL_ACTIVO"));
        assertFalse(update.matcher(legacy).find());
    }

    /** La convención pública se mantiene coordinada con los parámetros JDBC de los DAO. */
    @Test
    void contratosPublicosUsanElSelectorBdkm() {
        var jdbc = jdbc();
        assertEquals(
                39,
                jdbc.queryForObject(
                        "SELECT COUNT(*) FROM sys.procedures p JOIN sys.parameters a ON a.object_id=p.object_id "
                                + "WHERE (p.name LIKE 'CON[_]%' OR p.name LIKE 'SQL[_]%') AND a.name='@LITIPSQL' AND a.parameter_id=1",
                        Integer.class));
        assertEquals(
                0,
                jdbc.queryForObject(
                        "SELECT COUNT(*) FROM sys.procedures p JOIN sys.parameters a ON a.object_id=p.object_id "
                                + "WHERE (p.name LIKE 'CON[_]%' OR p.name LIKE 'SQL[_]%') AND a.name NOT LIKE '@L%'",
                        Integer.class));
    }

    private void sameResultOrError(
            JdbcTemplate jdbc, String original, String contract, Object... args) {
        List<Map<String, Object>> expected;
        try {
            expected = jdbc.queryForList(original, args);
        } catch (DataAccessException denied) {
            if (!(denied.getMostSpecificCause() instanceof java.sql.SQLException expectedError)) {
                throw denied; // Un fallo de conexión no cuenta como una denegación funcional.
            }
            var actual =
                    assertThrows(
                            DataAccessException.class, () -> jdbc.queryForList(contract, args));
            assertEquals(
                    expectedError.getErrorCode(),
                    ((java.sql.SQLException) actual.getMostSpecificCause()).getErrorCode());
            return;
        }
        assertEquals(expected, jdbc.queryForList(contract, args), contract);
    }
}
