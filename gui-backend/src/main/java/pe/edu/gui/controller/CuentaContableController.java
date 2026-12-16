package pe.edu.gui.controller;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import pe.edu.gui.dto.Pagina;
import pe.edu.gui.security.Access;
import pe.edu.gui.service.CuentaContableService;

/** Referencias contables del proyecto, exclusivamente de consulta y con la seguridad vigente. */
@RestController
@RequestMapping("/api/accounting/accounts")
public class CuentaContableController {
    private final Access access;
    private final CuentaContableService service;

    public CuentaContableController(Access access, CuentaContableService service) {
        this.access = access;
        this.service = service;
    }

    @GetMapping
    @PreAuthorize("@access.has(authentication,1101)")
    public Pagina listar(Authentication auth, @RequestParam(defaultValue = "0") int page) {
        return service.listar(access.user(auth), page);
    }
}
