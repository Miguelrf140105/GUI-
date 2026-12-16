package pe.edu.gui.dao;

import org.springframework.stereotype.Repository;

import pe.edu.gui.interfaces.*;

import java.util.*;

/** Consultas parametrizadas; las reglas y el alcance se comprueban en SQL. */
@Repository
public class EgresoDAO implements IEgresoDAO {
    private final ISqlExecutor sql;

    public EgresoDAO(ISqlExecutor sql) {
        this.sql = sql;
    }

    public List<Map<String, Object>> detalle(int actor, long id, int view) {
        return sql.query(
                "EXEC INV.CON_EGRESO @LIUSUARI=?,@LITIPSQL=?,@LIIDREGI=?", actor, view, id);
    }

    public void asociarDocumento(int actor, long id, int documentId) {
        sql.execute(
                "EXEC INV.SQL_EGRESO @LITIPSQL=1,@LIUSUARI=?,@LIIDREGI=?,@LIDOCUME=?",
                actor,
                id,
                documentId);
    }
}
