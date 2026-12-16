package pe.edu.gui.controller;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

/** Routes owned by Angular; never forwards API or missing asset requests to HTML. */
@Controller
@ConditionalOnProperty(name = "gui.frontend.enabled", havingValue = "true")
public class FrontendController {
    @GetMapping({"/", "/login", "/recuperar-contrasena", "/dashboard", "/inventario",
            "/movimientos", "/ubicaciones", "/mantenimiento", "/proveedores",
            "/ingresos", "/egresos", "/documentos", "/reportes", "/usuarios",
            "/roles", "/configuracion", "/auditoria", "/a/{token}"})
    public String application() {
        return "forward:/index.html";
    }
}
