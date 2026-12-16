package pe.edu.gui.controller;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import pe.edu.gui.dto.AssetEdit;
import pe.edu.gui.security.Access;
import pe.edu.gui.service.ActivoEdicionService;

import java.util.Map;

import javax.validation.Valid;

/** Correcciones administrativas de una unidad; la identidad se obtiene de la sesión. */
@RestController
@RequestMapping("/api/assets/{id}/edit")
@PreAuthorize(
        "@access.has(authentication,301) and @access.has(authentication,302) and @access.has(authentication,504)")
public class ActivoEdicionController {
    private final Access access;
    private final ActivoEdicionService service;

    public ActivoEdicionController(Access access, ActivoEdicionService service) {
        this.access = access;
        this.service = service;
    }

    /** Carga todos los datos de edición y las versiones que debe devolver el formulario. */
    @GetMapping
    public Map<String, Object> obtener(Authentication auth, @PathVariable int id) {
        return service.obtener(access.user(auth), id);
    }

    /** Guarda una corrección atómica sin aceptar un código patrimonial en el contrato. */
    @PostMapping
    public void guardar(
            Authentication auth, @PathVariable int id, @Valid @RequestBody AssetEdit body) {
        service.guardar(access.user(auth), id, body);
    }
}
