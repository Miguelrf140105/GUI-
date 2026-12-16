package pe.edu.gui.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.fasterxml.jackson.databind.ObjectMapper;

import org.junit.jupiter.api.Test;

import pe.edu.gui.interfaces.IValoracionDAO;

import java.util.*;

/** Controles de integridad del catálogo, datos faltantes y continuidad entre páginas. */
class CuentaContableServiceTest {
    @Test
    void incluyeLasDieciochoCuentasSinInventarTasasNiCrearPoliticas() throws Exception {
        var dao = mock(IValoracionDAO.class);
        when(dao.politicas(1))
                .thenReturn(
                        List.of(
                                Map.of(
                                        "accountCode",
                                        "336111",
                                        "depreciable",
                                        true,
                                        "annualRate",
                                        new java.math.BigDecimal("25"),
                                        "usefulLifeMonths",
                                        48,
                                        "residualPercent",
                                        0)));
        var service = new CuentaContableService(new ObjectMapper(), dao);
        var first = service.listar(1, 0);
        var second = service.listar(1, 1);
        assertEquals(10, first.rows().size());
        assertEquals(8, second.rows().size());
        assertTrue(first.hasMore());
        assertFalse(second.hasMore());
        var all = new ArrayList<>(first.rows());
        all.addAll(second.rows());
        assertEquals(18, all.stream().map(r -> r.get("accountCode")).distinct().count());
        var vehicle =
                all.stream()
                        .filter(r -> r.get("accountCode").equals("334111"))
                        .findFirst()
                        .orElseThrow();
        assertEquals(false, vehicle.get("policyConfigured"));
        assertNull(vehicle.get("annualRate"));
        assertNull(vehicle.get("residualPercent"));
        assertNull(vehicle.get("depreciable"));
        assertNull(vehicle.get("usefulLifeMonths"));
        var depreciation =
                all.stream()
                        .filter(r -> r.get("accountCode").equals("391351"))
                        .findFirst()
                        .orElseThrow();
        assertEquals("DEPRECIACION", depreciation.get("kind"));
        assertNull(depreciation.get("annualRate"));
        var computer =
                all.stream()
                        .filter(r -> r.get("accountCode").equals("336111"))
                        .findFirst()
                        .orElseThrow();
        assertEquals(48, computer.get("usefulLifeMonths"));
        assertEquals(new java.math.BigDecimal("25"), computer.get("annualRate"));
        var software =
                all.stream()
                        .filter(r -> r.get("accountCode").equals("341211"))
                        .findFirst()
                        .orElseThrow();
        assertEquals("INTANGIBLE", software.get("kind"));
        assertEquals(false, software.get("policyConfigured"));
        assertEquals(true, software.get("rateReferenceOnly"));
        assertEquals(new java.math.BigDecimal("25"), software.get("annualRate"));
        assertNull(software.get("usefulLifeMonths"));
        assertTrue(service.listar(1, 2).rows().isEmpty());
        assertThrows(IllegalArgumentException.class, () -> service.listar(1, -1));
    }
}
