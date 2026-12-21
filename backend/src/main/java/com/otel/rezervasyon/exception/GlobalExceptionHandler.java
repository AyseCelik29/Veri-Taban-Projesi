package com.otel.rezervasyon.exception;

import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.sql.SQLException;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.stream.Collectors;

@RestControllerAdvice
public class GlobalExceptionHandler {

    @ExceptionHandler(BadCredentialsException.class)
    public ResponseEntity<Map<String, Object>> handleBadCredentials(BadCredentialsException ex) {
        return build(HttpStatus.UNAUTHORIZED, "E-posta veya sifre hatali.");
    }

    @ExceptionHandler(AccessDeniedException.class)
    public ResponseEntity<Map<String, Object>> handleAccessDenied(AccessDeniedException ex) {
        return build(HttpStatus.FORBIDDEN, "Bu islem icin yetkiniz bulunmuyor.");
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<Map<String, Object>> handleValidation(MethodArgumentNotValidException ex) {
        String msg = ex.getBindingResult().getFieldErrors().stream()
                .map(e -> e.getField() + ": " + e.getDefaultMessage())
                .collect(Collectors.joining(", "));
        return build(HttpStatus.BAD_REQUEST, msg);
    }

    @ExceptionHandler(IllegalArgumentException.class)
    public ResponseEntity<Map<String, Object>> handleIllegalArg(IllegalArgumentException ex) {
        return build(HttpStatus.BAD_REQUEST, ex.getMessage());
    }

    @ExceptionHandler(IllegalStateException.class)
    public ResponseEntity<Map<String, Object>> handleIllegalState(IllegalStateException ex) {
        return build(HttpStatus.CONFLICT, ex.getMessage());
    }

    @ExceptionHandler(DataAccessException.class)
    public ResponseEntity<Map<String, Object>> handleDataAccess(DataAccessException ex) {
        SQLException sqlEx = findSqlException(ex);
        if (sqlEx != null) {
            String state = sqlEx.getSQLState();
            String message = cleanPgMessage(sqlEx.getMessage());
            if ("23505".equals(state)) {
                return build(HttpStatus.CONFLICT, message, "DB_CONFLICT_OR_TRIGGER");
            }
            if ("23503".equals(state)) {
                return build(HttpStatus.CONFLICT, "Bu kayit baska tablolarla iliskili oldugu icin silinemez veya gecersiz referans verildi.", "FK_VIOLATION");
            }
            if ("23514".equals(state) || "22007".equals(state)) {
                return build(HttpStatus.BAD_REQUEST, message, "DB_CHECK_VIOLATION");
            }
            return build(HttpStatus.BAD_REQUEST, message, "DB_ERROR_" + state);
        }
        return build(HttpStatus.INTERNAL_SERVER_ERROR, "Veritabani islemi sirasinda hata olustu: " + ex.getMostSpecificCause().getMessage());
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<Map<String, Object>> handleGeneric(Exception ex) {
        SQLException sqlEx = findSqlException(ex);
        if (sqlEx != null && "23505".equals(sqlEx.getSQLState())) {
            return build(HttpStatus.CONFLICT, cleanPgMessage(sqlEx.getMessage()), "DB_CONFLICT_OR_TRIGGER");
        }
        return build(HttpStatus.BAD_REQUEST, ex.getMessage() != null ? ex.getMessage() : "Beklenmeyen bir hata olustu.");
    }

    private SQLException findSqlException(Throwable t) {
        while (t != null) {
            if (t instanceof SQLException sq) {
                return sq;
            }
            t = t.getCause();
        }
        return null;
    }

    private String cleanPgMessage(String raw) {
        if (raw == null) return "Veritabani kural ihlali.";
        String cleaned = raw.replace("ERROR: ", "");
        int idx = cleaned.indexOf("\n  Where:");
        if (idx > 0) cleaned = cleaned.substring(0, idx);
        int idx2 = cleaned.indexOf("\n  Detail:");
        if (idx2 > 0) cleaned = cleaned.substring(0, idx2);
        return cleaned.trim();
    }

    private ResponseEntity<Map<String, Object>> build(HttpStatus status, String message) {
        return build(status, message, status.name());
    }

    private ResponseEntity<Map<String, Object>> build(HttpStatus status, String message, String code) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("timestamp", LocalDateTime.now().toString());
        body.put("status", status.value());
        body.put("error", code);
        body.put("message", message);
        return ResponseEntity.status(status).body(body);
    }
}
