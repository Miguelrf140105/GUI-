package pe.edu.gui.exception;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataAccessException;
import org.springframework.http.ResponseEntity;
import org.springframework.http.MediaType;
import java.util.Map;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.sql.SQLException;
import java.util.NoSuchElementException;

/** Traduce errores de validación, acceso y persistencia a respuestas HTTP para la web. */
@RestControllerAdvice
public class ApiErrors {

    private static final Logger LOG = LoggerFactory.getLogger(ApiErrors.class);

    /** Devuelve el motivo de una validación de negocio que el usuario puede corregir. */
    @ExceptionHandler(IllegalArgumentException.class)
    ResponseEntity<Map<String, Object>> invalid(IllegalArgumentException e) {
        return problem(400, e.getMessage());
    }

    /** Responde a errores de los DTO sin exponer el detalle interno de Bean Validation. */
    @ExceptionHandler(MethodArgumentNotValidException.class)
    ResponseEntity<Map<String, Object>> validation(MethodArgumentNotValidException e) {
        var fields = new java.util.LinkedHashMap<String, String>();
        for (var error : e.getBindingResult().getFieldErrors()) {
            String field = error.getField();
            String label = switch (field.replaceAll(".*\\.", "")) {
                case "name" -> "Nombre";
                case "username" -> "Nombre de usuario";
                case "password" -> "Contraseña";
                case "email" -> "Correo";
                case "typeId" -> "Tipo";
                case "institutionId" -> "Institución";
                case "assetId" -> "Activo";
                case "date" -> "Fecha";
                case "number" -> "Serie y número";
                case "reason" -> "Motivo";
                case "description" -> "Descripción";
                case "technicianId" -> "Técnico responsable";
                case "document" -> "Identificación";
                case "roleIds" -> "Roles asignados";
                case "locationIds" -> "Ubicaciones autorizadas";
                default -> "Campo " + field;
            };
            String reason = switch (error.getCode() == null ? "" : error.getCode()) {
                case "NotNull", "NotBlank", "NotEmpty" -> "es obligatorio";
                case "Email" -> "introduce un correo válido";
                case "Positive" -> "selecciona un valor válido mayor que cero";
                case "Size" -> {
                    var constraint = error.unwrap(javax.validation.ConstraintViolation.class);
                    var attributes = constraint.getConstraintDescriptor().getAttributes();
                    yield "mínimo " + attributes.get("min") + " y máximo " + attributes.get("max") + " caracteres o elementos";
                }
                case "DecimalMin" -> "el importe está por debajo del mínimo permitido";
                case "Digits" -> "revisa el número de dígitos y decimales permitidos";
                default -> "el valor no es válido";
            };
            fields.putIfAbsent(field, label + ": " + reason + ".");
        }
        var response = problem(400, String.join(" ", fields.values()));
        var body = new java.util.LinkedHashMap<String, Object>(response.getBody());
        body.put("fieldErrors", fields);
        return ResponseEntity.status(400).contentType(response.getHeaders().getContentType()).body(body);
    }

    /** Indica que el recurso solicitado no existe. */
    @ExceptionHandler(NoSuchElementException.class)
    ResponseEntity<Map<String, Object>> missing(NoSuchElementException e) {
        return problem(404, e.getMessage());
    }

    /** Responde sin revelar información adicional de un recurso al que no se tiene acceso. */
    @ExceptionHandler(AccessDeniedException.class)
    ResponseEntity<Map<String, Object>> denied(AccessDeniedException e) {
        return problem(403, "No tiene acceso a esta acción o recurso.");
    }

    /**
     * Traduce los códigos SQL conocidos; los fallos técnicos no exponen consultas ni credenciales
     * al cliente.
     */
    @ExceptionHandler(DataAccessException.class)
    ResponseEntity<Map<String, Object>> database(DataAccessException e) {
        Throwable root = e.getMostSpecificCause();
        if (root instanceof SQLException s) {
            int code = s.getErrorCode();
            if (code == 51003) {
                return problem(403, "No tiene acceso a esta acción o recurso.");
            }
            if (code == 51004) {
                return problem(404, "Registro inexistente.");
            }
            if (code >= 51000 && code <= 51099) {
                return problem(code == 51009 ? 409 : 400, s.getMessage());
            }
            if (code == 2601 || code == 2627) {
                return problem(
                        409,
                        "Ya existe un registro con esos identificadores, o el activo tiene un movimiento pendiente.");
            }
            if (code == 229) {
                return problem(503, "La cuenta de conexión del sistema no tiene permiso para completar esta operación. Contacta al administrador.");
            }
            if (code == 1205 || code == 1222) {
                return problem(503, "Los datos están ocupados por otra operación. Espera unos segundos e inténtalo de nuevo.");
            }
            if (code == 547) {
                return problem(400, "Revise las relaciones, cantidades y valores seleccionados.");
            }
        }
        if (root instanceof SQLException sqlError) {
            LOG.error("Error de persistencia SQL: codigo={}, estado={}", sqlError.getErrorCode(), sqlError.getSQLState());
        } else {
            LOG.error("Error de persistencia: {}", root.getClass().getSimpleName());
        }
        return problem(503, "No se pudo completar la operación por un problema del servidor o de acceso a los datos. Contacta al administrador.");
    }

    /** Construye una respuesta de error con estado HTTP y descripción. */
    private ResponseEntity<Map<String, Object>> problem(int status, String detail) {
        return ResponseEntity.status(status).contentType(MediaType.valueOf("application/problem+json"))
                .body(Map.of("type", "about:blank", "title", org.springframework.http.HttpStatus.valueOf(status).getReasonPhrase(), "status", status, "detail", detail));
    }
}
