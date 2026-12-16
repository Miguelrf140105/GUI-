package pe.edu.gui.service;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.edu.gui.dto.Valoracion;
import pe.edu.gui.interfaces.IValoracionDAO;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Une la instantánea persistida con un cálculo a fecha de corte, sin generar asientos contables.
 */
@Service
public class ValoracionService {
    private final IValoracionDAO dao;

    public ValoracionService(IValoracionDAO dao) {
        this.dao = dao;
    }

    /** Lee las políticas sin inferir tasas por el nombre de un producto. */
    public List<Map<String, Object>> politicas(int actor) {
        return dao.politicas(actor);
    }

    /** Delega la inicialización bajo bloqueo, permiso, alcance y auditoría SQL. */
    @Transactional
    public void inicializar(int actor, int asset, Valoracion.Inicial body) {
        if (asset < 1) throw new IllegalArgumentException("Activo inválido");
        dao.inicializar(actor, asset, body);
    }

    /** El precio desconocido se conserva como desconocido: nunca se convierte a cero. */
    public Map<String, Object> obtener(int actor, int asset, LocalDate cutoff) {
        LocalDate date = cutoff == null ? LocalDate.now(ZoneId.of("America/Lima")) : cutoff;
        var rows = dao.obtener(actor, asset);
        if (rows.isEmpty()) return Map.of("configured", false, "currency", "PEN");
        var result = new LinkedHashMap<>(rows.get(0));
        LocalDate acquisition = date(result.get("acquisitionDate"));
        if (acquisition != null && date.isBefore(acquisition))
            throw new IllegalArgumentException(
                    "La fecha de corte es anterior al ingreso del activo");
        result.put("acquisitionDate", acquisition == null ? null : acquisition.toString());
        LocalDate start = date(result.get("availableForUseDate"));
        LocalDate disposal = date(result.get("disposalDate"));
        // Fechas civiles ISO: evita timestamps y desplazamientos de zona al consumir la ficha.
        result.put("availableForUseDate", start == null ? null : start.toString());
        result.put("disposalDate", disposal == null ? null : disposal.toString());
        // Un egreso confirmado detiene el cálculo; los traslados y mantenimientos no lo detienen.
        LocalDate effective = disposal != null && disposal.isBefore(date) ? disposal : date;
        var calculation =
                Depreciacion.calcular(
                        (BigDecimal) result.get("unitPrice"),
                        (BigDecimal) result.get("residualValue"),
                        Boolean.TRUE.equals(result.get("depreciable")),
                        result.get("usefulLifeMonths") == null
                                ? null
                                : ((Number) result.get("usefulLifeMonths")).intValue(),
                        start,
                        effective);
        result.put("configured", true);
        result.put("cutoffDate", date.toString());
        result.put("annualDepreciation", calculation.annualDepreciation());
        result.put("accumulatedDepreciation", calculation.accumulatedDepreciation());
        result.put("carryingAmount", calculation.carryingAmount());
        return result;
    }

    private static LocalDate date(Object value) {
        return value == null ? null : LocalDate.parse(value.toString().substring(0, 10));
    }
}
