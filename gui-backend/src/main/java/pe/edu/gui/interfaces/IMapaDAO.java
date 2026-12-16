package pe.edu.gui.interfaces;

import java.util.List;
import java.util.Map;

/** Lectura del inventario asignado a una ubicación, con autorización en SQL. */
public interface IMapaDAO {
    List<Map<String,Object>> equipos(int actor, int location, int offset, int take);
}
