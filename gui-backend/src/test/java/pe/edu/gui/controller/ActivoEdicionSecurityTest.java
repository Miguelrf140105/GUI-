package pe.edu.gui.controller;

import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.context.annotation.Import;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextImpl;
import org.springframework.security.web.context.HttpSessionSecurityContextRepository;
import org.springframework.test.web.servlet.MockMvc;

import pe.edu.gui.config.SecurityConfig;
import pe.edu.gui.security.Access;
import pe.edu.gui.security.GuiPrincipal;
import pe.edu.gui.service.ActivoEdicionService;
import pe.edu.gui.service.SeguridadService;

import java.util.List;
import java.util.Map;

/** Usa los filtros y la autorización reales; los datos son dobles, sin conexión a SQL. */
@WebMvcTest({ActivoEdicionController.class, CuentaContableController.class})
@Import({SecurityConfig.class, Access.class})
class ActivoEdicionSecurityTest {
    @Autowired MockMvc mvc;
    @MockBean ActivoEdicionService editor;
    @MockBean SeguridadService security;
    @MockBean pe.edu.gui.service.CuentaContableService accounts;

    private MockHttpSession session() {
        var session = new MockHttpSession();
        var auth =
                new UsernamePasswordAuthenticationToken(
                        new GuiPrincipal(42, "prueba", "hash", 7), null, List.of());
        session.setAttribute(
                HttpSessionSecurityContextRepository.SPRING_SECURITY_CONTEXT_KEY,
                new SecurityContextImpl(auth));
        when(security.passwordVersion(42)).thenReturn(7);
        return session;
    }

    @Test
    void elCatalogoContableExigeSuPermisoYNoAceptaOtroActorPorQuery() throws Exception {
        var session = session();
        mvc.perform(get("/api/accounting/accounts").session(session))
                .andExpect(status().isForbidden());
        verifyNoInteractions(accounts);
        when(security.tienePermiso(42, 1101)).thenReturn(true);
        when(accounts.listar(42, 1)).thenReturn(new pe.edu.gui.dto.Pagina(List.of(), 1, 10, false));
        mvc.perform(get("/api/accounting/accounts?page=1&usuario=1").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.size").value(10));
        verify(accounts).listar(42, 1);
        verify(accounts, never()).listar(eq(1), anyInt());
    }

    @Test
    void exigeSesion() throws Exception {
        mvc.perform(get("/api/assets/2/edit")).andExpect(status().isUnauthorized());
        verifyNoInteractions(editor);
    }

    @Test
    void exigeTodosLosPermisosAunqueLaSesionEsteAutenticada() throws Exception {
        var session = session();
        when(security.tienePermiso(42, 301)).thenReturn(true);
        when(security.tienePermiso(42, 302)).thenReturn(true);
        mvc.perform(get("/api/assets/2/edit").session(session)).andExpect(status().isForbidden());
        verifyNoInteractions(editor);
    }

    @Test
    void permiteLeerConPermisosVigentes() throws Exception {
        var session = session();
        when(security.tienePermiso(eq(42), anyInt())).thenReturn(true);
        when(editor.obtener(42, 2)).thenReturn(Map.of("code", "MIC-000024"));
        mvc.perform(get("/api/assets/2/edit").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value("MIC-000024"));
        verify(editor).obtener(42, 2);
    }

    @Test
    void rechazaEscrituraSinCsrfInclusoConPermisos() throws Exception {
        var session = session();
        when(security.tienePermiso(eq(42), anyInt())).thenReturn(true);
        mvc.perform(
                        post("/api/assets/2/edit")
                                .session(session)
                                .contentType("application/json")
                                .content("{}"))
                .andExpect(status().isForbidden());
        verifyNoInteractions(editor);
    }

    @Test
    void invalidaLaSesionSiCambioLaClave() throws Exception {
        var session = session();
        when(security.passwordVersion(42)).thenReturn(8);
        mvc.perform(get("/api/assets/2/edit").session(session))
                .andExpect(status().isUnauthorized());
        verifyNoInteractions(editor);
    }
}
