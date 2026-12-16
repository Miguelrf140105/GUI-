package pe.edu.gui.controller;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import pe.edu.gui.dto.Valoracion;
import pe.edu.gui.security.Access;
import pe.edu.gui.service.ValoracionService;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

import javax.validation.Valid;

/**
 * La sesión identifica al contador; los importes no admiten un usuario ejecutor enviado por el
 * cliente.
 */
@RestController
@RequestMapping("/api")
public class ValoracionController {
    private final Access access;
    private final ValoracionService service;

    public ValoracionController(Access access, ValoracionService service) {
        this.access = access;
        this.service = service;
    }

    /** Consulta las categorías contables disponibles para recepción o configuración. */
    @GetMapping("/depreciation/policies")
    @PreAuthorize("@access.has(authentication,301) or @access.has(authentication,1101)")
    public List<Map<String, Object>> politicas(Authentication auth) {
        return service.politicas(access.user(auth));
    }

    /** Devuelve el cálculo de una unidad autorizada al corte solicitado. */
    @GetMapping("/assets/{id}/valuation")
    @PreAuthorize("@access.has(authentication,301)")
    public Map<String, Object> obtener(
            Authentication auth,
            @PathVariable int id,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
                    LocalDate cutoff) {
        return service.obtener(access.user(auth), id, cutoff);
    }

    /** Registra el costo inicial histórico o completa una puesta en uso pendiente. */
    @PostMapping("/assets/{id}/valuation")
    @PreAuthorize(
            "@access.has(authentication,301) and @access.has(authentication,302) and @access.has(authentication,504)")
    public void inicializar(
            Authentication auth,
            @PathVariable int id,
            @Valid @RequestBody Valoracion.Inicial body) {
        service.inicializar(access.user(auth), id, body);
    }
}
