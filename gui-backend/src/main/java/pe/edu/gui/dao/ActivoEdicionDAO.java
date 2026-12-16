package pe.edu.gui.dao;

import org.springframework.stereotype.Repository;

import pe.edu.gui.dto.AssetEdit;
import pe.edu.gui.interfaces.IActivoEdicionDAO;
import pe.edu.gui.interfaces.ISqlExecutor;
import pe.edu.gui.utils.XmlPayload;

import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;

/** Adaptador SQL parametrizado; conserva el mismo contrato XML compatible con SQL Server 2014. */
@Repository
public class ActivoEdicionDAO implements IActivoEdicionDAO {
    private final ISqlExecutor sql;

    public ActivoEdicionDAO(ISqlExecutor sql) {
        this.sql = sql;
    }

    @Override
    public Map<String, Object> obtener(int actor, int id) {
        return sql
                .query("EXEC INV.CON_ACTIVO @LITIPSQL=5,@LIUSUARI=?,@LIACTIVO=?", actor, id)
                .stream()
                .findFirst()
                .orElseThrow(() -> new NoSuchElementException("No encontramos este equipo."));
    }

    @Override
    public List<Map<String, Object>> campos(int actor, int familyId) {
        return sql.query(
                "EXEC INV.CON_ACTIVO @LITIPSQL=6,@LIUSUARI=?,@LIFAMILI=?", actor, familyId);
    }

    @Override
    public List<Map<String, Object>> especificaciones(int actor, int id) {
        return sql.query("EXEC INV.CON_ACTIVO @LITIPSQL=3,@LIUSUARI=?,@LIACTIVO=?", actor, id);
    }

    @Override
    public void guardar(int actor, int id, AssetEdit body) {
        sql.execute(
                "EXEC INV.SQL_ACTIVO @LITIPSQL=2,@LIUSUARI=?,@LIACTIVO=?,@LXDATOSX=?",
                actor,
                id,
                XmlPayload.of(body));
    }
}
