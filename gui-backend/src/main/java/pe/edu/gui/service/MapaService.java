package pe.edu.gui.service;

import org.springframework.stereotype.Service;
import org.springframework.security.access.AccessDeniedException;
import pe.edu.gui.interfaces.IMapaDAO;
import pe.edu.gui.dto.Pagina;

/** Consulta de solo lectura; no incorpora reglas de edición ni de movimientos. */
@Service
public class MapaService {
    private final IMapaDAO dao;
    private final SeguridadService security;
    public MapaService(IMapaDAO dao, SeguridadService security) {
        this.dao=dao; this.security=security;
    }
    public Pagina equipos(int actor,int location,int page) {
        if(location<=0 || page<0 || page>100000)
            throw new IllegalArgumentException("Ubicación o página no válida.");
        if(!security.tienePermiso(actor,501) || !security.tienePermiso(actor,301))
            throw new AccessDeniedException("Permiso insuficiente.");
        var rows=dao.equipos(actor,location,page*10,11);
        return new Pagina(rows.subList(0,Math.min(rows.size(),10)),page,10,rows.size()>10);
    }
}
