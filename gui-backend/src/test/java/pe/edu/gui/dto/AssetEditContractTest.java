package pe.edu.gui.dto;

import static org.junit.jupiter.api.Assertions.*;

import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;

import org.junit.jupiter.api.Test;

/** Protege la lista de campos incluso con la configuración tolerante de Jackson en Spring Boot. */
class AssetEditContractTest {
    private final ObjectMapper json =
            new ObjectMapper()
                    .registerModule(new JavaTimeModule())
                    .disable(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES);

    @Test
    void rechazaIdentidadRolesYCamposDesconocidos() {
        for (String field : new String[] {"code", "token", "id", "roles", "permissions", "actor"}) {
            assertThrows(
                    com.fasterxml.jackson.core.JsonProcessingException.class,
                    () -> json.readValue("{\"" + field + "\":\"inyectado\"}", AssetEdit.class));
        }
        assertThrows(
                com.fasterxml.jackson.core.JsonProcessingException.class,
                () -> json.readValue("{\"valuation\":{\"roles\":[1]}}", AssetEdit.class));
    }

    @Test
    void recibeImportesConPrecisionDecimalExacta() throws Exception {
        var body =
                json.readValue(
                        "{\"valuation\":{\"unitPrice\":\"999999999999.99\",\"residualValue\":\"0.01\"}}",
                        AssetEdit.class);
        assertEquals(new java.math.BigDecimal("999999999999.99"), body.valuation().unitPrice());
        assertEquals(new java.math.BigDecimal("0.01"), body.valuation().residualValue());
    }
}
