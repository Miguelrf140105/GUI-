package pe.edu.gui.controller;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import pe.edu.gui.conexion.Conexion;
import pe.edu.gui.dao.ValoracionDAO;
import pe.edu.gui.security.Access;
import pe.edu.gui.service.ValoracionService;

import java.math.BigDecimal;
import java.time.LocalDate;

/** Prueba optativa del contrato HTTP → servicio → DAO → SQL real, solo en una copia aislada. */
@EnabledIfSystemProperty(
        named = "gui.sql.testUrl",
        matches = ".*databaseName=GUI_DEP_TEST_[^;]+;.*")
class ValoracionSqlTest {
    @Test
    void calculaDesdeLaInstantaneaSQLYExponeImportesHTTP() throws Exception {
        String url = System.getProperty("gui.sql.testUrl");
        var jdbc = new JdbcTemplate(new DriverManagerDataSource(url));
        assertTrue(
                jdbc.queryForObject("SELECT DB_NAME()", String.class).startsWith("GUI_DEP_TEST_"));
        int id =
                jdbc.queryForObject(
                        "SELECT MIN(ID_ACTIVO) FROM INV.ACTIVO_VALORACION WHERE PRECIO=4420 AND VIDA_MESES=48",
                        Integer.class);
        var service = new ValoracionService(new ValoracionDAO(new Conexion(jdbc)));
        var result = service.obtener(1, id, LocalDate.of(2026, 12, 31));
        assertEquals(new BigDecimal("184.17"), result.get("accumulatedDepreciation"));
        assertEquals(new BigDecimal("4235.83"), result.get("carryingAmount"));
        var access = mock(Access.class);
        when(access.user(any())).thenReturn(1);
        MockMvcBuilders.standaloneSetup(new ValoracionController(access, service))
                .build()
                .perform(get("/api/assets/" + id + "/valuation?cutoff=2026-12-31"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.unitPrice").value(4420))
                .andExpect(jsonPath("$.accumulatedDepreciation").value(184.17))
                .andExpect(jsonPath("$.availableForUseDate").value("2026-11-06"));
    }
}
