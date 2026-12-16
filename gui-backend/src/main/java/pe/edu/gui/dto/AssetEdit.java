package pe.edu.gui.dto;

import com.fasterxml.jackson.annotation.JsonAnySetter;

import pe.edu.gui.dto.Requests.Specification;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import javax.validation.Valid;
import javax.validation.constraints.*;

/**
 * Corrección de una unidad física. Código patrimonial, QR e identidad no forman parte de la
 * entrada.
 */
public record AssetEdit(
        @NotNull UUID editKey,
        @NotBlank @Pattern(regexp = "[0-9A-Fa-f]{16}") String expectedVersion,
        @Pattern(regexp = "[0-9A-Fa-f]{16}") String expectedValuationVersion,
        @NotBlank @Size(max = 200) String name,
        @Size(max = 80) String brand,
        @Size(max = 80) String model,
        @Size(max = 100) String serial,
        @NotNull @Positive Integer familyId,
        @Positive Integer locationId,
        @Positive Integer responsibleId,
        @NotNull Integer stateId,
        @NotNull LocalDate acquisitionDate,
        @NotNull @Size(max = 100) List<@NotNull @Valid Specification> specifications,
        @Valid Valuation valuation,
        @NotBlank @Size(max = 500) String reason) {

    /** Lista explícita de campos: no se admiten roles, códigos ni propiedades adicionales. */
    @JsonAnySetter
    public void rechazarCampo(String field, Object value) {
        throw new IllegalArgumentException(
                "La solicitud contiene un campo que no se puede editar.");
    }

    /**
     * Valores propios de esta unidad, con decimales exactos y sin modificar la política de su
     * categoría.
     */
    public record Valuation(
            @NotNull @Positive Integer accountingCategoryId,
            @NotNull
                    @DecimalMin("0")
                    @DecimalMax("999999999999.99")
                    @Digits(integer = 12, fraction = 2)
                    BigDecimal unitPrice,
            @NotNull
                    @DecimalMin("0")
                    @DecimalMax("999999999999.99")
                    @Digits(integer = 12, fraction = 2)
                    BigDecimal residualValue,
            @NotNull Boolean depreciable,
            @Min(1) @Max(1200) Integer usefulLifeMonths,
            LocalDate availableForUseDate) {
        @JsonAnySetter
        public void rechazarCampo(String field, Object value) {
            throw new IllegalArgumentException("La valoración contiene un campo no admitido.");
        }
    }
}
