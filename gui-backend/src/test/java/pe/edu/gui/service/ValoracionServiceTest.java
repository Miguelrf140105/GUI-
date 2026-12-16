package pe.edu.gui.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import org.junit.jupiter.api.Test;

import pe.edu.gui.interfaces.IValoracionDAO;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.List;

/** Protege el tratamiento de faltantes y el corte por baja. */
class ValoracionServiceTest {
    @Test
    void conservaPrecioDesconocidoSinConvertirloACero() {
        var dao = mock(IValoracionDAO.class);
        when(dao.obtener(1, 10)).thenReturn(List.of());
        var result = new ValoracionService(dao).obtener(1, 10, LocalDate.of(2026, 12, 31));
        assertEquals(false, result.get("configured"));
        assertFalse(result.containsKey("unitPrice"));
    }

    @Test
    void detieneLaDepreciacionEnLaFechaDeSalidaConfirmada() {
        var dao = mock(IValoracionDAO.class);
        var row = new HashMap<String, Object>();
        row.put("unitPrice", new BigDecimal("1200"));
        row.put("residualValue", BigDecimal.ZERO);
        row.put("depreciable", true);
        row.put("usefulLifeMonths", 12);
        row.put("availableForUseDate", java.sql.Date.valueOf("2026-01-15"));
        row.put("disposalDate", java.sql.Date.valueOf("2026-03-31"));
        when(dao.obtener(1, 10)).thenReturn(List.of(row));
        var service = new ValoracionService(dao);
        assertEquals(
                new BigDecimal("300.00"),
                service.obtener(1, 10, LocalDate.of(2026, 12, 31)).get("accumulatedDepreciation"));
        assertEquals(
                new BigDecimal("100.00"),
                service.obtener(1, 10, LocalDate.of(2026, 1, 31)).get("accumulatedDepreciation"));
    }
}
