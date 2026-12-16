package pe.edu.gui.dao;

import org.springframework.stereotype.Repository;

import pe.edu.gui.dto.Valoracion;
import pe.edu.gui.interfaces.ISqlExecutor;
import pe.edu.gui.interfaces.IValoracionDAO;
import pe.edu.gui.utils.XmlPayload;

import java.util.List;
import java.util.Map;

/** Persistencia parametrizada. Los procedimientos aplican permiso y alcance también en SQL. */
@Repository
public class ValoracionDAO implements IValoracionDAO {
    private final ISqlExecutor sql;

    public ValoracionDAO(ISqlExecutor sql) {
        this.sql = sql;
    }

    public List<Map<String, Object>> politicas(int actor) {
        return sql.query("EXEC INV.CON_DEPRECIACION @LITIPSQL=1,@LIUSUARI=?", actor);
    }

    public List<Map<String, Object>> obtener(int actor, int asset) {
        return sql.query(
                "EXEC INV.CON_DEPRECIACION @LITIPSQL=2,@LIUSUARI=?,@LIACTIVO=?", actor, asset);
    }

    public void inicializar(int actor, int asset, Valoracion.Inicial body) {
        sql.execute(
                "EXEC INV.SQL_VALORACION @LITIPSQL=1,@LIUSUARI=?,@LIACTIVO=?,@LXDATOSX=?",
                actor,
                asset,
                XmlPayload.of(body));
    }
}
