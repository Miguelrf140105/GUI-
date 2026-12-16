package pe.edu.gui.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import org.junit.jupiter.api.Test;

import pe.edu.gui.interfaces.IConsultaDAO;

import java.util.List;
import java.util.Map;

/** No convierte una restricción de catálogos en un fallo de toda la carga del usuario. */
class ConsultaServiceTest {
    @Test
    void limitaClientesAntiguosADiezSinSaltarFilasEntrePaginas() {
        var dao = mock(IConsultaDAO.class);
        var rows =
                java.util.stream.IntStream.rangeClosed(11, 21)
                        .mapToObj(id -> Map.<String, Object>of("id", id))
                        .toList();
        when(dao.listarConfiguracion(1, null, 10, 11)).thenReturn(rows);
        var page = new ConsultaService(dao, mock(SeguridadService.class)).pagina(1, 110, 1, 50);
        assertEquals(10, page.size());
        assertEquals(10, page.rows().size());
        assertTrue(page.hasMore());
        assertEquals(11, page.rows().get(0).get("id"));
        assertEquals(20, page.rows().get(9).get("id"));
        verify(dao).listarConfiguracion(1, null, 10, 11);
    }

    @Test
    void conservaElCodigoCanonicoYDelegaElFiltroAntesDePaginar() {
        var dao = mock(IConsultaDAO.class);
        when(dao.listarConfiguracion(1, "CATEGORIA_BIEN", 10, 11))
                .thenReturn(List.of(Map.of("id", 305, "groupCode", "CATEGORIA_BIEN")));
        var service = new ConsultaService(dao, mock(SeguridadService.class));
        var page = service.pagina(1, 110, 1, 10, "CATEGORIA_BIEN");
        assertEquals(305, page.rows().get(0).get("id"));
        assertEquals("CATEGORIA_BIEN", page.rows().get(0).get("groupCode"));
        verify(dao).listarConfiguracion(1, "CATEGORIA_BIEN", 10, 11);
        verify(dao, never()).listar(anyInt(), anyInt(), anyInt(), anyInt());
        assertThrows(
                IllegalArgumentException.class,
                () -> service.pagina(1, 30, 0, 10, "CATEGORIA_BIEN"));
    }

    @Test
    void omiteListasRestringidasPeroConservaLosCatalogosPermitidos() {
        var dao = mock(IConsultaDAO.class);
        var security = mock(SeguridadService.class);
        when(security.tienePermiso(7, 402)).thenReturn(true);
        when(dao.lookup(7, 2)).thenReturn(List.of(Map.of("id", 1, "name", "Laptop")));
        var result = new ConsultaService(dao, security).lookups(7);
        assertEquals(13, result.size());
        assertEquals(List.of(), result.get("permissions"));
        assertEquals(List.of(), result.get("roles"));
        assertEquals(List.of(Map.of("id", 1, "name", "Laptop")), result.get("families"));
        verify(dao, never()).lookup(7, 11);
        verify(dao, never()).lookup(7, 12);
        verify(dao).lookup(7, 5);
    }

    @Test
    void conservaLosCatalogosAdministrativosConPermisosVigentes() {
        var dao = mock(IConsultaDAO.class);
        var security = mock(SeguridadService.class);
        when(security.tienePermiso(eq(1), anyInt())).thenReturn(true);
        new ConsultaService(dao, security).lookups(1);
        verify(dao).lookup(1, 11);
        verify(dao).lookup(1, 12);
    }
}
