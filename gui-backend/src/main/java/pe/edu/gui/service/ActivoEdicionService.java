package pe.edu.gui.service;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.edu.gui.dto.AssetEdit;
import pe.edu.gui.interfaces.IActivoEdicionDAO;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.*;

/**
 * Reglas de corrección de ficha: características tipadas, valoración coherente y preservación del
 * historial.
 */
@Service
public class ActivoEdicionService {
    private final IActivoEdicionDAO dao;

    public ActivoEdicionService(IActivoEdicionDAO dao) {
        this.dao = dao;
    }

    /** Normaliza fechas civiles y agrega las características sin exponer datos de autenticación. */
    public Map<String, Object> obtener(int actor, int id) {
        var row = new LinkedHashMap<>(dao.obtener(actor, id));
        for (String key : List.of("acquisitionDate", "availableForUseDate")) {
            Object value = row.get(key);
            if (value != null) row.put(key, value.toString().substring(0, 10));
        }
        row.put("specifications", dao.especificaciones(actor, id));
        return row;
    }

    /** Valida en Java; SQL vuelve a comprobar alcance, versiones y restricciones bajo bloqueo. */
    @Transactional
    public void guardar(int actor, int id, AssetEdit body) {
        var current = dao.obtener(actor, id);
        int previousState = ((Number) current.get("stateId")).intValue();
        // Una corrección de ficha no es un traslado ni una transición de mantenimiento.
        if (body.stateId() != previousState
                || !Objects.equals(current.get("locationId"), body.locationId()))
            throw new IllegalArgumentException(
                    "Para cambiar la ubicación o el estado, registra un movimiento del equipo.");
        var definitions = new HashMap<Integer, Map<String, Object>>();
        for (var field : dao.campos(actor, body.familyId()))
            definitions.put(((Number) field.get("id")).intValue(), field);
        // Un atributo histórico puede mantenerse al corregir una unidad del mismo tipo.
        if (((Number) current.get("familyId")).intValue() == body.familyId()) {
            for (var old : dao.especificaciones(actor, id))
                definitions.putIfAbsent(((Number) old.get("id")).intValue(), old);
        }
        validarCaracteristicas(body, definitions);
        if (Boolean.TRUE.equals(current.get("valuationConfigured")) && body.valuation() == null)
            throw new IllegalArgumentException(
                    "Completa la valoración del equipo; no se puede borrar desde esta ficha.");
        if (body.valuation() != null) {
            var value = body.valuation();
            if (value.residualValue().compareTo(value.unitPrice()) > 0)
                throw new IllegalArgumentException("El valor residual no puede superar el precio.");
            if (value.depreciable() != (value.usefulLifeMonths() != null))
                throw new IllegalArgumentException(
                        "Indica la vida útil solo si el equipo se deprecia.");
            if (value.availableForUseDate() != null
                    && value.availableForUseDate().isBefore(body.acquisitionDate()))
                throw new IllegalArgumentException(
                        "La puesta en uso no puede ser anterior a la adquisición.");
        }
        dao.guardar(actor, id, body);
    }

    /** No infiere reglas por nombres: cada definición declara texto, número, sí/no o fecha. */
    private static void validarCaracteristicas(
            AssetEdit body, Map<Integer, Map<String, Object>> definitions) {
        var supplied = new HashSet<Integer>();
        for (var spec : body.specifications()) {
            var field = definitions.get(spec.id());
            if (field == null || !supplied.add(spec.id()))
                throw new IllegalArgumentException(
                        "Revisa las características del tipo de equipo.");
            String value = spec.value().strip();
            int type = field.get("dataType") instanceof Number n ? n.intValue() : 1;
            try {
                if (type == 2) new BigDecimal(value);
                if (type == 3 && !List.of("0", "1").contains(value))
                    throw new IllegalArgumentException();
                if (type == 4) LocalDate.parse(value);
            } catch (IllegalArgumentException | DateTimeParseException error) {
                throw new IllegalArgumentException("Revisa el valor de " + field.get("name") + ".");
            }
        }
        for (var entry : definitions.entrySet()) {
            if (Boolean.TRUE.equals(entry.getValue().get("required"))
                    && !supplied.contains(entry.getKey()))
                throw new IllegalArgumentException(
                        "Completa " + entry.getValue().get("name") + ".");
        }
    }
}
