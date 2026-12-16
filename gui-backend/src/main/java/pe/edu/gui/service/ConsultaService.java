package pe.edu.gui.service;

import org.springframework.stereotype.Service;

import pe.edu.gui.dto.Pagina;
import pe.edu.gui.interfaces.IConsultaDAO;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Casos de uso para listados paginados, catálogos de selección y dashboard. Coordina validaciones y
 * acceso a persistencia.
 */
@Service
public class ConsultaService {

    private final IConsultaDAO dao;
    private final SeguridadService seguridad;

    public ConsultaService(IConsultaDAO dao, SeguridadService seguridad) {
        this.dao = dao;
        this.seguridad = seguridad;
    }

    /**
     * Valida los límites y solicita una fila adicional para saber si existe otra página sin contar
     * todo el inventario.
     */
    public Pagina pagina(int actor, int module, int page, int size) {
        return pagina(actor, module, page, size, null);
    }

    /** En Configuración se filtra usando el código canónico antes de paginar en SQL. */
    public Pagina pagina(int actor, int module, int page, int size, String groupCode) {
        if (!Set.of(10, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140, 150).contains(module)
                || page < 0
                || page > 100000
                || size < 1
                || size > 100) {
            throw new IllegalArgumentException("Paginación o módulo inválido");
        }
        // El tamaño efectivo también se devuelve a clientes antiguos que aún pidan 50/100.
        // Calcular el desplazamiento con el mismo tamaño evita omitir filas entre páginas.
        size = Math.min(size, 10);
        String code = groupCode == null || groupCode.isBlank() ? null : groupCode.strip();
        if (code != null && (module != 110 || !code.matches("[A-Za-z0-9_]{1,50}")))
            throw new IllegalArgumentException("Código de grupo inválido");
        var rows =
                module == 110
                        ? dao.listarConfiguracion(actor, code, page * size, size + 1)
                        : dao.listar(actor, module, page * size, size + 1);
        return new Pagina(
                rows.subList(0, Math.min(rows.size(), size)), page, size, rows.size() > size);
    }

    public List<Map<String, Object>> gruposConfiguracion(int actor) {
        return dao.gruposConfiguracion(actor);
    }

    /**
     * Reúne los catálogos necesarios para los formularios. Las claves coinciden con el contrato del
     * frontend.
     */
    public Map<String, Object> lookups(int actor) {
        String[] keys = {
            "parameters",
            "families",
            "locations",
            "people",
            "institutions",
            "products",
            "movementTypes",
            "intakeLines",
            "specifications",
            "categorySpecifications",
            "permissions",
            "roles",
            "familySpecifications"
        };
        Map<String, Object> out = new LinkedHashMap<>();
        for (int i = 0; i < keys.length; i++) {
            int type = i + 1;
            // El SP no devuelve resultset para listas restringidas. No consultar catálogos
            // administrativos sin permiso: la respuesta conserva sus claves con listas vacías.
            boolean allowed =
                    switch (type) {
                        case 5 ->
                                seguridad.tienePermiso(actor, 701)
                                        || seguridad.tienePermiso(actor, 402)
                                        || seguridad.tienePermiso(actor, 1301)
                                        || seguridad.tienePermiso(actor, 1402);
                        case 11 -> seguridad.tienePermiso(actor, 1001);
                        case 12 -> seguridad.tienePermiso(actor, 901);
                        default -> true;
                    };
            out.put(keys[i], allowed ? dao.lookup(actor, type) : List.of());
        }
        return out;
    }

    /** Consulta los resúmenes visibles para el usuario. Los cálculos se realizan en SQL Server. */
    public Map<String, Object> dashboard(int actor) {
        return Map.of("monthly", dao.dashboard(actor, 1), "categories", dao.dashboard(actor, 2));
    }
}
