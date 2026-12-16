package pe.edu.gui.service;

import static org.junit.jupiter.api.Assertions.*;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;

/** Casos del Excel y límites que impiden sobredepreciar o convertir precios desconocidos a cero. */
class DepreciacionTest {
    private Depreciacion.Resultado calculate(
            String cost, String residual, Integer months, String start, String cutoff) {
        return Depreciacion.calcular(
                new BigDecimal(cost),
                new BigDecimal(residual),
                months != null,
                months,
                start == null ? null : LocalDate.parse(start),
                LocalDate.parse(cutoff));
    }

    @Test
    void reproduceComputadoraDelExcel() {
        var result = calculate("4420", "0", 48, "2026-11-06", "2026-12-31");
        assertEquals(new BigDecimal("184.17"), result.accumulatedDepreciation());
        assertEquals(new BigDecimal("4235.83"), result.carryingAmount());
    }

    @Test
    void reproduceMueblesDelExcel() {
        var result = calculate("2301.42", "0", 120, "2026-11-15", "2026-12-31");
        assertEquals(new BigDecimal("38.36"), result.accumulatedDepreciation());
        assertEquals(new BigDecimal("2263.06"), result.carryingAmount());
    }

    @Test
    void limitaLaAcumuladaAlCostoMenosResidual() {
        var result = calculate("1000", "100", 12, "2024-02-29", "2026-12-31");
        assertEquals(new BigDecimal("900.00"), result.accumulatedDepreciation());
        assertEquals(new BigDecimal("100.00"), result.carryingAmount());
    }

    @Test
    void reconoceSoloMesesCerradosIncluidoElMesInicial() {
        assertEquals(
                new BigDecimal("0.00"),
                calculate("1200", "0", 12, "2026-11-15", "2026-11-29").accumulatedDepreciation());
        assertEquals(
                new BigDecimal("100.00"),
                calculate("1200", "0", 12, "2026-11-15", "2026-11-30").accumulatedDepreciation());
        assertEquals(
                new BigDecimal("100.00"),
                calculate("1200", "0", 12, "2026-11-15", "2026-12-11").accumulatedDepreciation());
    }

    @Test
    void noDepreciaAntesDelUsoNiTerrenos() {
        assertEquals(
                new BigDecimal("0.00"),
                calculate("1000", "0", 12, null, "2026-12-31").accumulatedDepreciation());
        assertEquals(
                new BigDecimal("0.00"),
                calculate("1000", "0", 12, "2027-01-01", "2026-12-31").accumulatedDepreciation());
        assertEquals(
                new BigDecimal("1000.00"),
                calculate("1000", "0", null, "2000-01-01", "2026-12-31").carryingAmount());
    }

    @Test
    void aceptaCeroExplicitoYAgotaCentimosAlFinal() {
        assertEquals(
                new BigDecimal("0.00"),
                calculate("0", "0", 12, "2026-01-01", "2026-12-31").carryingAmount());
        assertEquals(
                new BigDecimal("0.01"),
                calculate("0.01", "0", 3, "2026-01-31", "2026-03-31").accumulatedDepreciation());
    }

    @Test
    void rechazaDatosInvalidos() {
        assertThrows(
                IllegalArgumentException.class,
                () -> calculate("100", "101", 12, null, "2026-12-31"));
        assertThrows(
                IllegalArgumentException.class, () -> calculate("-1", "0", 12, null, "2026-12-31"));
        assertThrows(
                IllegalArgumentException.class, () -> calculate("100", "0", 0, null, "2026-12-31"));
    }
}
