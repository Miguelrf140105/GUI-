package pe.edu.gui.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

import javax.validation.constraints.*;

/** Contratos monetarios en PEN; una fecha nula significa que aún no está disponible para uso. */
public final class Valoracion {
    private Valoracion() {}

    /** La valoración inicial se registra una sola vez; no reescribe estimaciones anteriores. */
    public record Inicial(
            @NotNull @Positive Integer accountingCategoryId,
            @NotNull
                    @DecimalMin("0")
                    @DecimalMax("999999999999.99")
                    @Digits(integer = 12, fraction = 2)
                    BigDecimal unitPrice,
            LocalDate availableForUseDate) {}
}
