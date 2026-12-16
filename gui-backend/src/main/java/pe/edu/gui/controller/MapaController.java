package pe.edu.gui.controller;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import pe.edu.gui.dto.Pagina;
import pe.edu.gui.security.Access;
import pe.edu.gui.service.MapaService;

@RestController
@RequestMapping("/api/locations")
public class MapaController {
    private final Access access;
    private final MapaService service;
    public MapaController(Access access,MapaService service) {this.access=access;this.service=service;}
    /** El actor viene de la sesión; conocer un ID de ambiente no concede acceso. */
    @GetMapping("/{id}/assets")
    @PreAuthorize("@access.has(authentication,501) and @access.has(authentication,301)")
    public Pagina equipos(Authentication auth,@PathVariable int id,
                         @RequestParam(defaultValue="0") int page) {
        return service.equipos(access.user(auth),id,page);
    }
}
