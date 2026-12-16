package pe.edu.gui.service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.YearMonth;
import java.time.temporal.ChronoUnit;

/** Línea recta mensual, según el control UNID: el primer mes se reconoce íntegro a su cierre. */
public final class Depreciacion {
    private Depreciacion() {}

    public record Resultado(
            BigDecimal annualDepreciation,
            BigDecimal accumulatedDepreciation,
            BigDecimal carryingAmount) {}

    /** Redondea únicamente el resultado a céntimos y nunca consume el valor residual. */
    public static Resultado calcular(
            BigDecimal cost,
            BigDecimal residual,
            boolean depreciable,
            Integer lifeMonths,
            LocalDate start,
            LocalDate cutoff) {
        if (cost == null
                || residual == null
                || cost.signum() < 0
                || residual.signum() < 0
                || residual.compareTo(cost) > 0
                || cutoff == null
                || (depreciable && (lifeMonths == null || lifeMonths < 1 || lifeMonths > 1200))) {
            throw new IllegalArgumentException("Parámetros de depreciación inválidos");
        }
        BigDecimal base = cost.subtract(residual);
        BigDecimal annual =
                depreciable
                        ? base.multiply(BigDecimal.valueOf(12))
                                .divide(BigDecimal.valueOf(lifeMonths), 2, RoundingMode.HALF_UP)
                        : BigDecimal.ZERO.setScale(2);
        BigDecimal accumulated = BigDecimal.ZERO;
        if (depreciable && start != null && !cutoff.isBefore(start)) {
            YearMonth lastClosed = YearMonth.from(cutoff);
            if (cutoff.getDayOfMonth() != lastClosed.lengthOfMonth())
                lastClosed = lastClosed.minusMonths(1);
            long months =
                    Math.max(
                            0,
                            Math.min(
                                    lifeMonths,
                                    ChronoUnit.MONTHS.between(YearMonth.from(start), lastClosed)
                                            + 1));
            // No sumar cuotas ya redondeadas: mantiene exactitud y agota la base al final de la
            // vida útil.
            accumulated =
                    base.multiply(BigDecimal.valueOf(months))
                            .divide(BigDecimal.valueOf(lifeMonths), 2, RoundingMode.HALF_UP);
        }
        accumulated = accumulated.min(base).setScale(2, RoundingMode.HALF_UP);
        return new Resultado(
                annual, accumulated, cost.subtract(accumulated).setScale(2, RoundingMode.HALF_UP));
    }
}
