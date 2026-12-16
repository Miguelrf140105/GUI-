package pe.edu.gui.controller;

import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import pe.edu.gui.security.Access;
import pe.edu.gui.service.ValoracionService;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.Map;

/** Comprueba el contrato HTTP y validación de importes antes de llegar a persistencia. */
class ValoracionControllerTest {
    private MockMvc mvc;
    private ValoracionService service;

    @BeforeEach
    void setup() {
        service = mock(ValoracionService.class);
        var access = mock(Access.class);
        when(access.user(any())).thenReturn(1);
        mvc = MockMvcBuilders.standaloneSetup(new ValoracionController(access, service)).build();
    }

    @Test
    void noExponeEscrituraDePoliticasNiParaElAdministrador() throws Exception {
        for (var request :
                new org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder[] {
                    post("/api/depreciation/policies"), put("/api/depreciation/policies"),
                    patch("/api/depreciation/policies"), delete("/api/depreciation/policies")
                }) {
            mvc.perform(request.contentType("application/json").content("{}"))
                    .andExpect(status().isMethodNotAllowed());
        }
        verifyNoInteractions(service);
    }

    @Test
    void mantieneLaConsultaDePoliticas() throws Exception {
        when(service.politicas(1))
                .thenReturn(java.util.List.of(Map.of("name", "Cómputo", "usefulLifeMonths", 48)));
        mvc.perform(get("/api/depreciation/policies"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].usefulLifeMonths").value(48));
    }

    @Test
    void publicaImportesNumericosConCorteISO() throws Exception {
        when(service.obtener(1, 10, LocalDate.of(2026, 12, 31)))
                .thenReturn(
                        Map.of(
                                "configured",
                                true,
                                "unitPrice",
                                new BigDecimal("4420.00"),
                                "accumulatedDepreciation",
                                new BigDecimal("184.17")));
        mvc.perform(get("/api/assets/10/valuation?cutoff=2026-12-31"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accumulatedDepreciation").value(184.17));
    }

    @Test
    void rechazaPrecioAusenteNegativoYFraccionesDeCentimo() throws Exception {
        for (String price : new String[] {"null", "-1", "1.001"}) {
            mvc.perform(
                            post("/api/assets/10/valuation")
                                    .contentType("application/json")
                                    .content(
                                            "{\"unitPrice\":"
                                                    + price
                                                    + ",\"accountingCategoryId\":5}"))
                    .andExpect(status().isBadRequest());
        }
        verifyNoInteractions(service);
    }

    @Test
    void admiteCeroExplicitoYFechaPendiente() throws Exception {
        mvc.perform(
                        post("/api/assets/10/valuation")
                                .contentType("application/json")
                                .content("{\"unitPrice\":0,\"accountingCategoryId\":5}"))
                .andExpect(status().isOk());
        verify(service)
                .inicializar(
                        eq(1),
                        eq(10),
                        argThat(
                                body ->
                                        body.unitPrice().signum() == 0
                                                && body.availableForUseDate() == null));
    }
}
