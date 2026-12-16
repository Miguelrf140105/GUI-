package pe.edu.gui.dao;

import org.springframework.stereotype.Repository;
import pe.edu.gui.interfaces.IMapaDAO;
import pe.edu.gui.interfaces.ISqlExecutor;
import java.util.List;
import java.util.Map;

@Repository
public class MapaDAO implements IMapaDAO {
    private final ISqlExecutor sql;
    public MapaDAO(ISqlExecutor sql) { this.sql=sql; }
    @Override
    public List<Map<String,Object>> equipos(int actor,int location,int offset,int take) {
        return sql.query("EXEC INV.CON_MAPA @LITIPSQL=1,@LIUSUARI=?,@LIUBICAC=?,@LIOFFSET=?,@LITOMAR=?",
                actor,location,offset,take);
    }
}
