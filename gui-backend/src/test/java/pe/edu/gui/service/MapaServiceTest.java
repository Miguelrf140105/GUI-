package pe.edu.gui.service;

import org.junit.jupiter.api.Test;
import org.springframework.security.access.AccessDeniedException;
import pe.edu.gui.interfaces.IMapaDAO;
import java.util.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class MapaServiceTest {
    @Test void paginaDiezYConservaElIdDeUbicacion() {
        var dao=mock(IMapaDAO.class);var security=mock(SeguridadService.class);
        when(security.tienePermiso(7,501)).thenReturn(true);
        when(security.tienePermiso(7,301)).thenReturn(true);
        var rows=new ArrayList<Map<String,Object>>();
        for(int i=0;i<11;i++)rows.add(Map.of("id",i,"locationId",22));
        when(dao.equipos(7,22,20,11)).thenReturn(rows);
        var page=new MapaService(dao,security).equipos(7,22,2);
        assertEquals(10,page.rows().size());assertTrue(page.hasMore());
        verify(dao).equipos(7,22,20,11);
    }
    @Test void noConsultaSinAmbosPermisosNiConIdentificadoresInvalidos() {
        var dao=mock(IMapaDAO.class);var security=mock(SeguridadService.class);
        var service=new MapaService(dao,security);
        assertThrows(AccessDeniedException.class,()->service.equipos(7,22,0));
        when(security.tienePermiso(7,501)).thenReturn(true);
        assertThrows(AccessDeniedException.class,()->service.equipos(7,22,0));
        assertThrows(IllegalArgumentException.class,()->service.equipos(7,-1,0));
        assertThrows(IllegalArgumentException.class,()->service.equipos(7,22,-1));
        verifyNoInteractions(dao);
    }
}
