package pe.edu.gui.dao;

import org.springframework.stereotype.Repository;

import pe.edu.gui.interfaces.IConsultaDAO;
import pe.edu.gui.interfaces.ISqlExecutor;

import java.util.List;
import java.util.Map;

/**
 * Acceso a los procedimientos almacenados de listados paginados, catálogos de selección y
 * dashboard. No contiene estado de pantalla.
 */
@Repository
public class ConsultaDAO implements IConsultaDAO {

    private final ISqlExecutor sql;

    public ConsultaDAO(ISqlExecutor sql) {
        this.sql = sql;
    }

    /**
     * Obtiene una página del módulo indicado, limitada a los datos que puede consultar el usuario.
     */
    @Override
    public List<Map<String, Object>> listar(int actor, int module, int offset, int take) {
        // Solo este mapa de constantes elige el SP; ningún nombre procede del cliente.
        String statement =
                switch (module) {
                    case 10 ->
                            "EXEC INV.CON_RESUMEN @LIUSUARI=?,@LITIPSQL=3,@LIOFFSET=?,@LITOMAR=?";
                    case 30 -> "EXEC INV.CON_ACTIVO @LIUSUARI=?,@LITIPSQL=7,@LIOFFSET=?,@LITOMAR=?";
                    case 40 ->
                            "EXEC INV.CON_MOVIMIENTO @LIUSUARI=?,@LITIPSQL=1,@LIOFFSET=?,@LITOMAR=?";
                    case 50 ->
                            "EXEC INV.CON_UBICACION @LIUSUARI=?,@LITIPSQL=1,@LIOFFSET=?,@LITOMAR=?";
                    case 60 ->
                            "EXEC INV.CON_MANTENIMIENTO @LIUSUARI=?,@LITIPSQL=1,@LIOFFSET=?,@LITOMAR=?";
                    case 70 ->
                            "EXEC DOC.CON_DOCUMENTO @LIUSUARI=?,@LITIPSQL=1,@LIOFFSET=?,@LITOMAR=?";
                    case 80 ->
                            "EXEC INV.CON_REPORTE @LIUSUARI=?,@LITIPSQL=1,@LIOFFSET=?,@LITOMAR=?";
                    case 90 ->
                            "EXEC SEC.CON_USUARIO @LIUSUARI=?,@LITIPSQL=5,@LIOFFSET=?,@LITOMAR=?";
                    case 100 -> "EXEC SEC.CON_ROL @LIUSUARI=?,@LITIPSQL=2,@LIOFFSET=?,@LITOMAR=?";
                    case 110 ->
                            "EXEC INV.CON_CONFIGURACION @LIUSUARI=?,@LITIPSQL=3,@LIOFFSET=?,@LITOMAR=?";
                    case 120 ->
                            "EXEC AUD.CON_EVENTO @LIUSUARI=?,@LITIPSQL=1,@LIOFFSET=?,@LITOMAR=?";
                    case 130 ->
                            "EXEC INV.CON_PROVEEDOR @LIUSUARI=?,@LITIPSQL=2,@LIOFFSET=?,@LITOMAR=?";
                    case 140 ->
                            "EXEC INV.CON_INGRESO @LIUSUARI=?,@LITIPSQL=4,@LIOFFSET=?,@LITOMAR=?";
                    case 150 ->
                            "EXEC INV.CON_EGRESO @LIUSUARI=?,@LITIPSQL=1,@LIOFFSET=?,@LITOMAR=?";
                    default -> throw new IllegalArgumentException("Módulo de consulta no válido");
                };
        return sql.query(statement, actor, offset, take);
    }

    @Override
    public List<Map<String, Object>> gruposConfiguracion(int actor) {
        return sql.query("EXEC INV.CON_CONFIGURACION @LITIPSQL=1,@LIUSUARI=?", actor);
    }

    @Override
    public List<Map<String, Object>> listarConfiguracion(
            int actor, String groupCode, int offset, int take) {
        return sql.query(
                "EXEC INV.CON_CONFIGURACION @LITIPSQL=2,@LIUSUARI=?,@LSCODGRU=?,@LIOFFSET=?,@LITOMAR=?",
                actor,
                groupCode,
                offset,
                take);
    }

    /** Consulta uno de los catálogos de selección autorizados para el usuario. */
    @Override
    public List<Map<String, Object>> lookup(int actor, int type) {
        return sql.query("EXEC INV.CON_CATALOGO @LIUSUARI=?,@LITIPSQL=?", actor, type);
    }

    /** Consulta los resúmenes visibles para el usuario. Los cálculos se realizan en SQL Server. */
    @Override
    public List<Map<String, Object>> dashboard(int actor, int view) {
        return sql.query("EXEC INV.CON_RESUMEN @LIUSUARI=?,@LITIPSQL=?", actor, view);
    }
}
