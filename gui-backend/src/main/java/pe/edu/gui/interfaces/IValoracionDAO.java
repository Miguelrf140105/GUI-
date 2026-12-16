package pe.edu.gui.interfaces;

import pe.edu.gui.dto.Valoracion;

import java.util.List;
import java.util.Map;

/** Contrato de persistencia de políticas y valoraciones; no expone SQL a los servicios. */
public interface IValoracionDAO {
    /** Catálogo de políticas con revisión esperada y tasa equivalente. */
    List<Map<String, Object>> politicas(int actor);

    /** Lee la instantánea autorizada y una eventual salida definitiva. */
    List<Map<String, Object>> obtener(int actor, int asset);

    /** Registra la valoración inicial o completa una fecha pendiente. */
    void inicializar(int actor, int asset, Valoracion.Inicial body);
}
