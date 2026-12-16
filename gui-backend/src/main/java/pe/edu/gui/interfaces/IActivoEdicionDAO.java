package pe.edu.gui.interfaces;

import pe.edu.gui.dto.AssetEdit;

import java.util.List;
import java.util.Map;

/**
 * Persistencia de la edición por unidad; el servicio no conoce nombres de tablas ni procedimientos.
 */
public interface IActivoEdicionDAO {
    /** Ficha con versiones para prevenir sobrescrituras concurrentes. */
    Map<String, Object> obtener(int actor, int id);

    /** Definiciones permitidas por el tipo de equipo elegido. */
    List<Map<String, Object>> campos(int actor, int familyId);

    /** Valores actuales de características para conservar atributos históricos del mismo tipo. */
    List<Map<String, Object>> especificaciones(int actor, int id);

    /** Confirma la ficha y su historial de corrección de manera atómica. */
    void guardar(int actor, int id, AssetEdit body);
}
