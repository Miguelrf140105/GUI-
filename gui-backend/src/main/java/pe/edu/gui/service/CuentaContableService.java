package pe.edu.gui.service;

import com.fasterxml.jackson.databind.ObjectMapper;

import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Service;

import pe.edu.gui.dto.Pagina;
import pe.edu.gui.interfaces.IValoracionDAO;

import java.io.IOException;
import java.util.*;
import java.util.stream.Collectors;

/** Catálogo de referencia del Excel. No crea políticas ni transforma una tasa ausente en cero. */
@Service
public class CuentaContableService {
    public record Cuenta(
            String accountCode,
            String name,
            String kind,
            String sourceRange,
            String note,
            java.math.BigDecimal referenceAnnualRate,
            String rateSourceRange) {}

    public record Fuente(
            String sourceFile, String sourceSheet, String sourceSha256, List<Cuenta> accounts) {}

    private final List<Cuenta> accounts;
    private final IValoracionDAO valuation;

    public CuentaContableService(ObjectMapper json, IValoracionDAO valuation) throws IOException {
        this.valuation = valuation;
        try (var stream =
                new ClassPathResource("accounting/unid-2026-accounts.json").getInputStream()) {
            accounts = List.copyOf(json.readValue(stream, Fuente.class).accounts());
        }
        if (accounts.size() != 18
                || accounts.stream().map(Cuenta::accountCode).distinct().count() != accounts.size())
            throw new IllegalStateException(
                    "Catálogo contable incompleto o con cuentas duplicadas.");
    }

    /** Las seis políticas existentes se consultan sin cambiar su identidad o sus instantáneas. */
    public Pagina listar(int actor, int page) {
        if (page < 0 || page > 100000) throw new IllegalArgumentException("Página inválida");
        var policies =
                valuation.politicas(actor).stream()
                        .collect(
                                Collectors.toMap(
                                        row -> row.get("accountCode").toString(), row -> row));
        int start = Math.min(page * 10, accounts.size()),
                end = Math.min(start + 10, accounts.size());
        var rows = new ArrayList<Map<String, Object>>();
        for (var account : accounts.subList(start, end)) {
            var policy =
                    "ACTIVO".equals(account.kind()) ? policies.get(account.accountCode()) : null;
            var row = new LinkedHashMap<String, Object>();
            row.put("accountCode", account.accountCode());
            row.put("name", account.name());
            row.put("kind", account.kind());
            row.put("sourceRange", account.sourceRange());
            row.put("note", account.note());
            row.put("policyConfigured", policy != null);
            // Una cuenta de depreciación acumulada es una referencia, no otra categoría valorable.
            for (var key :
                    List.of("depreciable", "usefulLifeMonths", "annualRate", "residualPercent"))
                row.put(key, policy == null ? null : policy.get(key));
            // La tasa de software se conserva como referencia de amortización, sin convertirla
            // en una política activa ni deducir una vida útil de encabezados de otro período.
            boolean referenceOnly = policy == null && account.referenceAnnualRate() != null;
            row.put("rateReferenceOnly", referenceOnly);
            row.put("rateSourceRange", account.rateSourceRange());
            if (referenceOnly) row.put("annualRate", account.referenceAnnualRate());
            rows.add(row);
        }
        return new Pagina(rows, page, 10, end < accounts.size());
    }
}
