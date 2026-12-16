package pe.edu.gui.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import pe.edu.gui.dto.AssetEdit;
import pe.edu.gui.dto.Requests.Specification;
import pe.edu.gui.interfaces.IActivoEdicionDAO;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.*;

/** Reglas del editor en Java: tipos, residual, fechas y estados con salida confirmada. */
class ActivoEdicionServiceTest {
    private IActivoEdicionDAO dao;
    private ActivoEdicionService service;
    private Map<String, Object> current;

    @BeforeEach
    void setup() {
        dao = mock(IActivoEdicionDAO.class);
        service = new ActivoEdicionService(dao);
        current =
                new HashMap<>(
                        Map.of(
                                "stateId",
                                10,
                                "familyId",
                                1,
                                "locationId",
                                1,
                                "valuationConfigured",
                                false));
        when(dao.obtener(1, 2)).thenReturn(current);
        when(dao.campos(1, 1))
                .thenReturn(
                        List.of(
                                Map.of(
                                        "id",
                                        2,
                                        "name",
                                        "Memoria RAM",
                                        "dataType",
                                        2,
                                        "required",
                                        true)));
        when(dao.especificaciones(1, 2)).thenReturn(List.of());
    }

    private AssetEdit body(List<Specification> specs, AssetEdit.Valuation value, int state) {
        return new AssetEdit(
                UUID.randomUUID(),
                "0000000000001234",
                null,
                "Equipo",
                "Marca",
                "Modelo",
                "Serie",
                1,
                1,
                null,
                state,
                LocalDate.of(2026, 10, 1),
                specs,
                value,
                "Corrección comprobada");
    }

    @Test
    void permiteEditarCaracteristicasYEnviarCeroExplicito() {
        var body = body(List.of(new Specification(2, "0")), null, 10);
        service.guardar(1, 2, body);
        verify(dao).guardar(1, 2, body);
    }

    @Test
    void rechazaNumerosInvalidosDuplicadosYObligatoriosAusentes() {
        assertThrows(
                IllegalArgumentException.class,
                () ->
                        service.guardar(
                                1, 2, body(List.of(new Specification(2, "texto")), null, 10)));
        assertThrows(
                IllegalArgumentException.class,
                () ->
                        service.guardar(
                                1,
                                2,
                                body(
                                        List.of(
                                                new Specification(2, "8"),
                                                new Specification(2, "16")),
                                        null,
                                        10)));
        assertThrows(
                IllegalArgumentException.class,
                () -> service.guardar(1, 2, body(List.of(), null, 10)));
        verify(dao, never()).guardar(anyInt(), anyInt(), any());
    }

    @Test
    void noPermiteBajaDirectaNiReactivarUnaSalida() {
        assertThrows(
                IllegalArgumentException.class,
                () -> service.guardar(1, 2, body(List.of(new Specification(2, "8")), null, 11)));
        assertThrows(
                IllegalArgumentException.class,
                () -> service.guardar(1, 2, body(List.of(new Specification(2, "8")), null, 28)));
        current.put("stateId", 28);
        assertThrows(
                IllegalArgumentException.class,
                () -> service.guardar(1, 2, body(List.of(new Specification(2, "8")), null, 10)));
        verify(dao, never()).guardar(anyInt(), anyInt(), any());
    }

    @Test
    void noPermiteTrasladarElEquipoDesdeLaFicha() {
        current.put("locationId", 99);
        assertThrows(
                IllegalArgumentException.class,
                () -> service.guardar(1, 2, body(List.of(new Specification(2, "8")), null, 10)));
        verify(dao, never()).guardar(anyInt(), anyInt(), any());
    }

    @Test
    void validaResidualYFechaDeUsoContraLaAdquisicion() {
        var value =
                new AssetEdit.Valuation(
                        5,
                        new BigDecimal("100"),
                        new BigDecimal("101"),
                        true,
                        48,
                        LocalDate.of(2026, 11, 1));
        assertThrows(
                IllegalArgumentException.class,
                () -> service.guardar(1, 2, body(List.of(new Specification(2, "8")), value, 10)));
        var earlier =
                new AssetEdit.Valuation(
                        5,
                        new BigDecimal("100"),
                        BigDecimal.ZERO,
                        true,
                        48,
                        LocalDate.of(2026, 9, 1));
        assertThrows(
                IllegalArgumentException.class,
                () -> service.guardar(1, 2, body(List.of(new Specification(2, "8")), earlier, 10)));
    }

    @Test
    void noPermiteEliminarValoracionesExistentes() {
        current.put("valuationConfigured", true);
        assertThrows(
                IllegalArgumentException.class,
                () -> service.guardar(1, 2, body(List.of(new Specification(2, "8")), null, 10)));
    }
}
