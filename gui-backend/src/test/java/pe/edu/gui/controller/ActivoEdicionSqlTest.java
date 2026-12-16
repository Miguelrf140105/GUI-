package pe.edu.gui.controller;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import org.springframework.dao.DataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.transaction.support.TransactionTemplate;

import pe.edu.gui.conexion.Conexion;
import pe.edu.gui.dao.ActivoEdicionDAO;
import pe.edu.gui.dto.AssetEdit;
import pe.edu.gui.dto.Requests.Specification;
import pe.edu.gui.security.Access;
import pe.edu.gui.service.ActivoEdicionService;
import pe.edu.gui.utils.XmlPayload;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.*;

/** Integración optativa real. Rechaza cualquier base que no sea una copia GUI_EDIT_TEST_. */
@EnabledIfSystemProperty(
        named = "gui.edit.testUrl",
        matches = ".*databaseName=GUI_EDIT_TEST_[^;]+;.*")
class ActivoEdicionSqlTest {
    /** Conserva los campos existentes para enfocar cada prueba en una sola regla. */
    private AssetEdit correction(
            Map<String, Object> row, String brand, Integer location, int state) {
        return new AssetEdit(
                UUID.randomUUID(),
                (String) row.get("expectedVersion"),
                (String) row.get("expectedValuationVersion"),
                (String) row.get("name"),
                brand,
                (String) row.get("model"),
                (String) row.get("serial"),
                ((Number) row.get("familyId")).intValue(),
                location,
                (Integer) row.get("responsibleId"),
                state,
                LocalDate.parse(row.get("acquisitionDate").toString()),
                ((List<Map<String, Object>>) row.get("specifications"))
                        .stream()
                                .map(
                                        s ->
                                                new Specification(
                                                        ((Number) s.get("id")).intValue(),
                                                        s.get("value").toString()))
                                .toList(),
                Boolean.TRUE.equals(row.get("valuationConfigured"))
                        ? new AssetEdit.Valuation(
                                ((Number) row.get("accountingCategoryId")).intValue(),
                                (BigDecimal) row.get("unitPrice"),
                                (BigDecimal) row.get("residualValue"),
                                (Boolean) row.get("depreciable"),
                                (Integer) row.get("usefulLifeMonths"),
                                row.get("availableForUseDate") == null
                                        ? null
                                        : LocalDate.parse(
                                                row.get("availableForUseDate").toString()))
                        : null,
                "Comprobación aislada de integridad");
    }

    @Test
    void respetaElAlcanceYNoHeredaGaleriasDeReferenciasAjenas() {
        var jdbc =
                new JdbcTemplate(
                        new DriverManagerDataSource(System.getProperty("gui.edit.testUrl")));
        new TransactionTemplate(new DataSourceTransactionManager(jdbc.getDataSource()))
                .executeWithoutResult(
                        status -> {
                            try {
                                // Fixtures transaccionales: la cuenta y equipos originales se
                                // restauran al terminar.
                                jdbc.update("DELETE SEC.USUARIO_ALCANCE WHERE ID_USUARIO=657");
                                jdbc.update(
                                        "INSERT SEC.USUARIO_ALCANCE(ID_USUARIO,ID_UBICACION) VALUES(657,2)");
                                jdbc.update(
                                        "UPDATE INV.ACTIVO SET ID_UBICACION_ACTUAL=2 WHERE ID_ACTIVO=1");
                                jdbc.update(
                                        "UPDATE INV.ACTIVO SET ID_UBICACION_ACTUAL=3 WHERE ID_ACTIVO=2");
                                var dao = new ActivoEdicionDAO(new Conexion(jdbc));
                                var service = new ActivoEdicionService(dao);
                                var inside = service.obtener(657, 1);
                                var outside = service.obtener(1, 2);
                                assertThrows(DataAccessException.class, () -> dao.obtener(657, 2));
                                var marker = "Exclusiva-" + UUID.randomUUID();
                                jdbc.update(
                                        "INSERT INV.ITEM(DESCRIPCION,MARCA,MODELO,ID_FAMILIA,CREACION_USUARIO) VALUES(?,?,?,?,1)",
                                        inside.get("name"),
                                        marker,
                                        inside.get("model"),
                                        inside.get("familyId"));
                                int unrelated =
                                        jdbc.queryForObject(
                                                "SELECT MAX(ID_ITEM) FROM INV.ITEM WHERE MARCA=?",
                                                Integer.class,
                                                marker);
                                jdbc.update(
                                        "UPDATE INV.ACTIVO SET ID_ITEM=? WHERE ID_ACTIVO=2",
                                        unrelated);
                                var photo = UUID.randomUUID().toString();
                                jdbc.update(
                                        "INSERT GUI_EDIT_BF_TEST_01A26592.dbo.FOTO_PRODUCTO_BINARIO(ID_FOTO,CONTENIDO,MINIATURA,FECHA) VALUES(?,?,?,SYSUTCDATETIME())",
                                        photo,
                                        new byte[] {9, 8, 7},
                                        new byte[] {6});
                                jdbc.update(
                                        "INSERT DOC.FOTO_PRODUCTO(ID_FOTO,ID_ITEM,ID_USUARIO,NOMBRE,SHA256,TAMANO,TAMANO_MINIATURA,ANCHO,ALTO,PRINCIPAL,ESTADO_REGISTRO,FECHA) VALUES(?,?,1,?, ?,3,1,1,1,0,1,SYSUTCDATETIME())",
                                        photo,
                                        unrelated,
                                        marker,
                                        "0".repeat(64));
                                service.guardar(657, 1, correction(inside, marker, 2, 10));
                                int corrected =
                                        ((Number) service.obtener(657, 1).get("productId"))
                                                .intValue();
                                assertNotEquals(unrelated, corrected);
                                assertEquals(
                                        0,
                                        jdbc.queryForObject(
                                                "SELECT COUNT(*) FROM DOC.FOTO_PRODUCTO WHERE ID_ITEM=? AND NOMBRE=?",
                                                Integer.class,
                                                corrected,
                                                marker));
                                assertEquals(
                                        unrelated,
                                        jdbc.queryForObject(
                                                "SELECT ID_ITEM FROM INV.ACTIVO WHERE ID_ACTIVO=2",
                                                Integer.class));
                                assertEquals(
                                        0,
                                        jdbc.queryForObject(
                                                "SELECT CONVERT(INT,SEC.fnPuedeActivo(657,2))",
                                                Integer.class));
                                // La denegación SQL revierte toda esta transacción de fixtures.
                                assertThrows(
                                        DataAccessException.class,
                                        () ->
                                                dao.guardar(
                                                        657,
                                                        2,
                                                        correction(outside, marker, 3, 10)));
                            } finally {
                                status.setRollbackOnly();
                            }
                        });
    }

    @Test
    void sqlRechazaCambiosOperativosSinEscribirEventos() {
        var jdbc =
                new JdbcTemplate(
                        new DriverManagerDataSource(System.getProperty("gui.edit.testUrl")));
        var dao = new ActivoEdicionDAO(new Conexion(jdbc));
        var service = new ActivoEdicionService(dao);
        int id =
                jdbc.queryForObject(
                        "SELECT MIN(ID_ACTIVO) FROM INV.ACTIVO WHERE ESTADO_REGISTRO=10",
                        Integer.class);
        var before = service.obtener(1, id);
        int count =
                jdbc.queryForObject(
                        "SELECT COUNT(*) FROM INV.KARDEX_MOVIMIENTO WHERE ID_ACTIVO=?",
                        Integer.class,
                        id);
        int otherLocation =
                jdbc.queryForObject(
                        "SELECT MIN(ID_UBICACION) FROM INV.UBICACION WHERE ESTADO_REGISTRO=1 AND ID_UBICACION<>?",
                        Integer.class,
                        before.get("locationId"));
        for (var body :
                List.of(
                        correction(before, (String) before.get("brand"), otherLocation, 10),
                        correction(
                                before,
                                (String) before.get("brand"),
                                (Integer) before.get("locationId"),
                                11))) {
            assertThrows(DataAccessException.class, () -> dao.guardar(1, id, body));
            assertEquals(before, service.obtener(1, id));
        }
        assertEquals(
                count,
                jdbc.queryForObject(
                        "SELECT COUNT(*) FROM INV.KARDEX_MOVIMIENTO WHERE ID_ACTIVO=?",
                        Integer.class,
                        id));
    }

    @Test
    void mantieneSolicitudAutorizacionDespachoYRecepcionDelTraslado() {
        var jdbc =
                new JdbcTemplate(
                        new DriverManagerDataSource(System.getProperty("gui.edit.testUrl")));
        new TransactionTemplate(new DataSourceTransactionManager(jdbc.getDataSource()))
                .executeWithoutResult(
                        status -> {
                            try {
                                var sql = new Conexion(jdbc);
                                var service = new ActivoEdicionService(new ActivoEdicionDAO(sql));
                                int id =
                                        jdbc.queryForObject(
                                                "SELECT MIN(a.ID_ACTIVO) FROM INV.ACTIVO a WHERE a.ESTADO_REGISTRO=10 AND NOT EXISTS(SELECT 1 FROM INV.MOVIMIENTO m WHERE m.ID_ACTIVO=a.ID_ACTIVO AND m.ESTADO_REGISTRO IN(200,201,202))",
                                                Integer.class);
                                var before = service.obtener(1, id);
                                int destination =
                                        jdbc.queryForObject(
                                                "SELECT MIN(ID_UBICACION) FROM INV.UBICACION WHERE ESTADO_REGISTRO=1 AND ID_UBICACION<>?",
                                                Integer.class,
                                                before.get("locationId"));
                                service.guardar(
                                        1,
                                        id,
                                        correction(
                                                before,
                                                "Referencia-" + UUID.randomUUID(),
                                                (Integer) before.get("locationId"),
                                                10));
                                var movements =
                                        new pe.edu.gui.service.MovimientoService(
                                                new pe.edu.gui.dao.MovimientoDAO(sql));
                                var movement =
                                        movements.solicitar(
                                                1,
                                                new pe.edu.gui.dto.Requests.Movement(
                                                        id,
                                                        2,
                                                        destination,
                                                        null,
                                                        "Prueba de flujo existente",
                                                        UUID.randomUUID()));
                                assertEquals(
                                        before.get("locationId"),
                                        service.obtener(1, id).get("locationId"));
                                var transition =
                                        new pe.edu.gui.dto.Requests.Transition(movement.id());
                                movements.avanzar(
                                        1, pe.edu.gui.entity.EtapaMovimiento.AUTORIZAR, transition);
                                movements.avanzar(
                                        1, pe.edu.gui.entity.EtapaMovimiento.DESPACHAR, transition);
                                assertEquals(
                                        before.get("locationId"),
                                        service.obtener(1, id).get("locationId"));
                                movements.avanzar(
                                        1, pe.edu.gui.entity.EtapaMovimiento.RECIBIR, transition);
                                assertEquals(destination, service.obtener(1, id).get("locationId"));
                                assertEquals(
                                        203,
                                        jdbc.queryForObject(
                                                "SELECT ESTADO_REGISTRO FROM INV.MOVIMIENTO WHERE ID_MOVIMIENTO=?",
                                                Integer.class,
                                                movement.id()));
                            } finally {
                                status.setRollbackOnly();
                            }
                        });
    }

    @Test
    void conservaLaGaleriaAlCrearUnaReferenciaCorregida() {
        var jdbc =
                new JdbcTemplate(
                        new DriverManagerDataSource(System.getProperty("gui.edit.testUrl")));
        assertEquals(
                "GUI_EDIT_TEST_01A26592", jdbc.queryForObject("SELECT DB_NAME()", String.class));
        new TransactionTemplate(new DataSourceTransactionManager(jdbc.getDataSource()))
                .executeWithoutResult(
                        status -> {
                            try {
                                int id =
                                        jdbc.queryForObject(
                                                "SELECT MIN(ID_ACTIVO) FROM INV.ACTIVO WHERE ESTADO_REGISTRO=10",
                                                Integer.class);
                                var dao = new ActivoEdicionDAO(new Conexion(jdbc));
                                var service = new ActivoEdicionService(dao);
                                var before = service.obtener(1, id);
                                int product = ((Number) before.get("productId")).intValue();
                                var photo = UUID.randomUUID();
                                byte[] content = {1, 2, 3, 4, 5};
                                byte[] thumbnail = {6, 7, 8};
                                jdbc.update(
                                        "INSERT GUI_EDIT_BF_TEST_01A26592.dbo.FOTO_PRODUCTO_BINARIO(ID_FOTO,CONTENIDO,MINIATURA,FECHA) VALUES(?,?,?,SYSUTCDATETIME())",
                                        photo.toString(),
                                        content,
                                        thumbnail);
                                jdbc.update(
                                        "INSERT DOC.FOTO_PRODUCTO(ID_FOTO,ID_ITEM,ID_USUARIO,NOMBRE,SHA256,TAMANO,TAMANO_MINIATURA,ANCHO,ALTO,PRINCIPAL,ESTADO_REGISTRO,FECHA) VALUES(?,?,1,'Prueba aislada',?,5,3,1,1,0,1,SYSUTCDATETIME())",
                                        photo.toString(),
                                        product,
                                        "0".repeat(64));
                                var body =
                                        new AssetEdit(
                                                UUID.randomUUID(),
                                                (String) before.get("expectedVersion"),
                                                (String) before.get("expectedValuationVersion"),
                                                (String) before.get("name"),
                                                "Marca-" + UUID.randomUUID(),
                                                (String) before.get("model"),
                                                (String) before.get("serial"),
                                                ((Number) before.get("familyId")).intValue(),
                                                ((Number) before.get("locationId")).intValue(),
                                                null,
                                                10,
                                                LocalDate.parse(
                                                        before.get("acquisitionDate").toString()),
                                                List.of(),
                                                null,
                                                "Comprobación de galería");
                                service.guardar(1, id, body);
                                int corrected =
                                        ((Number) service.obtener(1, id).get("productId"))
                                                .intValue();
                                assertNotEquals(product, corrected);
                                var copied =
                                        jdbc.queryForMap(
                                                "SELECT b.CONTENIDO,b.MINIATURA FROM DOC.FOTO_PRODUCTO f JOIN GUI_EDIT_BF_TEST_01A26592.dbo.FOTO_PRODUCTO_BINARIO b ON b.ID_FOTO=f.ID_FOTO WHERE f.ID_ITEM=? AND f.NOMBRE='Prueba aislada'",
                                                corrected);
                                assertArrayEquals(content, (byte[]) copied.get("CONTENIDO"));
                                assertArrayEquals(thumbnail, (byte[]) copied.get("MINIATURA"));
                                assertEquals(
                                        1,
                                        jdbc.queryForObject(
                                                "SELECT COUNT(*) FROM DOC.FOTO_PRODUCTO WHERE ID_FOTO=? AND ID_ITEM=?",
                                                Integer.class,
                                                photo.toString(),
                                                product));
                            } finally {
                                status.setRollbackOnly();
                            } // Ningún archivo sintético permanece en la vista previa.
                        });
    }

    @Test
    void guardaTodaLaFichaSinCambiarCodigoNiOtrosEquipos() throws Exception {
        var jdbc =
                new JdbcTemplate(
                        new DriverManagerDataSource(System.getProperty("gui.edit.testUrl")));
        assertTrue(
                jdbc.queryForObject("SELECT DB_NAME()", String.class).startsWith("GUI_EDIT_TEST_"));
        int id =
                jdbc.queryForObject(
                        "SELECT MIN(a.ID_ACTIVO) FROM INV.ACTIVO a WHERE a.ESTADO_REGISTRO=10 AND EXISTS(SELECT 1 FROM INV.ACTIVO b WHERE b.ID_ITEM=a.ID_ITEM AND b.ID_ACTIVO<>a.ID_ACTIVO AND b.ESTADO_REGISTRO=10)",
                        Integer.class);
        var dao = new ActivoEdicionDAO(new Conexion(jdbc));
        var service = new ActivoEdicionService(dao);
        var before = service.obtener(1, id);
        int other =
                jdbc.queryForObject(
                        "SELECT MIN(ID_ACTIVO) FROM INV.ACTIVO WHERE ID_ITEM=? AND ID_ACTIVO<>? AND ESTADO_REGISTRO=10",
                        Integer.class,
                        before.get("productId"),
                        id);
        var otherBefore = service.obtener(1, other);
        int destination = ((Number) before.get("locationId")).intValue();
        int eventsBefore =
                jdbc.queryForObject(
                        "SELECT COUNT(*) FROM INV.KARDEX_MOVIMIENTO WHERE ID_ACTIVO=?",
                        Integer.class,
                        id);
        var value =
                new AssetEdit.Valuation(
                        5,
                        new BigDecimal("1500.25"),
                        new BigDecimal("100.25"),
                        true,
                        60,
                        LocalDate.of(2026, 11, 1));
        var key = UUID.randomUUID();
        var body =
                new AssetEdit(
                        key,
                        (String) before.get("expectedVersion"),
                        (String) before.get("expectedValuationVersion"),
                        "Equipo corregido",
                        "Marca corregida",
                        "Modelo corregido",
                        "SERIE-" + key.toString().substring(0, 8),
                        1,
                        destination,
                        1,
                        ((Number) before.get("stateId")).intValue(),
                        LocalDate.of(2026, 10, 1),
                        List.of(
                                new Specification(1, "Procesador verificado"),
                                new Specification(2, "16")),
                        value,
                        "Prueba aislada del editor");
        service.guardar(1, id, body);
        var after = service.obtener(1, id);
        assertEquals(before.get("code"), after.get("code"));
        assertEquals(before.get("token"), after.get("token"));
        assertEquals("Marca corregida", after.get("brand"));
        assertEquals("Modelo corregido", after.get("model"));
        assertEquals(1, ((Number) after.get("familyId")).intValue());
        assertEquals(destination, after.get("locationId"));
        assertEquals(before.get("stateId"), after.get("stateId"));
        assertEquals(
                eventsBefore,
                jdbc.queryForObject(
                        "SELECT COUNT(*) FROM INV.KARDEX_MOVIMIENTO WHERE ID_ACTIVO=?",
                        Integer.class,
                        id));
        assertEquals(new BigDecimal("1500.25"), after.get("unitPrice"));
        assertEquals(new BigDecimal("100.25"), after.get("residualValue"));
        assertEquals(60, after.get("usefulLifeMonths"));
        assertEquals("2026-10-01", after.get("acquisitionDate"));
        assertEquals("2026-11-01", after.get("availableForUseDate"));
        assertNotEquals(before.get("expectedVersion"), after.get("expectedVersion"));
        assertEquals(otherBefore, service.obtener(1, other));
        assertEquals(2, dao.especificaciones(1, id).size());
        int count =
                jdbc.queryForObject(
                        "SELECT COUNT(*) FROM INV.KARDEX_MOVIMIENTO WHERE ID_ACTIVO=?",
                        Integer.class,
                        id);
        service.guardar(1, id, body); // El reintento no duplica auditoría ni eventos.
        assertEquals(
                count,
                jdbc.queryForObject(
                        "SELECT COUNT(*) FROM INV.KARDEX_MOVIMIENTO WHERE ID_ACTIVO=?",
                        Integer.class,
                        id));
        assertEquals(
                1,
                jdbc.queryForObject(
                        "SELECT COUNT(*) FROM INV.ACTIVO_EDICION WHERE CLAVE=?",
                        Integer.class,
                        key.toString()));
        var stale =
                new AssetEdit(
                        UUID.randomUUID(),
                        body.expectedVersion(),
                        body.expectedValuationVersion(),
                        body.name(),
                        body.brand(),
                        body.model(),
                        body.serial(),
                        body.familyId(),
                        body.locationId(),
                        body.responsibleId(),
                        body.stateId(),
                        body.acquisitionDate(),
                        body.specifications(),
                        body.valuation(),
                        body.reason());
        assertThrows(DataAccessException.class, () -> service.guardar(1, id, stale));
        assertThrows(DataAccessException.class, () -> dao.obtener(999999, id));
        String attack =
                XmlPayload.of(stale).replace("</request>", "<code>CAMBIADO</code></request>");
        assertThrows(
                DataAccessException.class,
                () -> jdbc.update("EXEC INV.sp_ActivoEditar ?,?,?", 1, id, attack));
        assertEquals(before.get("code"), service.obtener(1, id).get("code"));
        var access = mock(Access.class);
        when(access.user(any())).thenReturn(1);
        MockMvcBuilders.standaloneSetup(new ActivoEdicionController(access, service))
                .build()
                .perform(get("/api/assets/" + id + "/edit"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.brand").value("Marca corregida"))
                .andExpect(jsonPath("$.acquisitionDate").value("2026-10-01"));
    }
}
