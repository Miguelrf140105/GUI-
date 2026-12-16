package pe.edu.gui.dao;

import pe.edu.gui.dto.ResultadoRegistro;
import pe.edu.gui.interfaces.ISqlExecutor;
import pe.edu.gui.utils.XmlPayload;

import java.util.Map;

/** Serialización del contrato SQL y parámetros JDBC. No decide reglas de negocio. */
abstract class BaseDAO {

    protected final ISqlExecutor sql;

    protected BaseDAO(ISqlExecutor sql) {
        this.sql = sql;
    }

    /**
     * Envía usuario, operación local y DTO XML al SP de la entidad. La sentencia procede de una
     * constante del DAO; sus valores se enlazan por JDBC. XML conserva compatibilidad con SQL
     * Server 2014.
     */
    protected ResultadoRegistro guardar(int actor, String statement, int type, Object dto) {
        var rows = sql.query(statement, actor, type, XmlPayload.of(dto));
        return new ResultadoRegistro(((Number) rows.get(0).get("id")).longValue());
    }

    /**
     * Convierte una columna numérica obligatoria de la proyección SQL al ID esperado por el
     * dominio.
     */
    protected static int number(Map<String, Object> row, String key) {
        return ((Number) row.get(key)).intValue();
    }

    /** Conserva null cuando la relación SQL es opcional. */
    protected static Integer optionalNumber(Map<String, Object> row, String key) {
        return row.get(key) == null ? null : number(row, key);
    }
}
