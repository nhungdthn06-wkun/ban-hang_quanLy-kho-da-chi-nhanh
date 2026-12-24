package com.dt02.banhang.khodachinhanh.security;

import java.util.function.Supplier;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * Gan danh tinh nguoi dung da xac thuc vao SESSION_CONTEXT(N'MaNV') cua SQL Server
 * trong cung mot transaction/connection HikariCP, va luon xoa (NULL) truoc khi tra ket noi ve pool.
 */
@Component
public class DbSessionRunner {

    private final JdbcTemplate jdbcTemplate;

    public DbSessionRunner(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    @Transactional
    public <T> T execute(Supplier<T> action) {
        String username = currentUsername();
        jdbcTemplate.update("EXEC dbo.usp_PhienLamViec_Dat @TenDangNhap = ?", username);
        try {
            return action.get();
        } finally {
            clearContextSafely();
        }
    }

    @Transactional
    public void executeVoid(Runnable action) {
        execute(() -> {
            action.run();
            return null;
        });
    }

    @Transactional(readOnly = true)
    public <T> T executeReadOnly(Supplier<T> action) {
        String username = currentUsername();
        jdbcTemplate.update("EXEC dbo.usp_PhienLamViec_Dat @TenDangNhap = ?", username);
        try {
            return action.get();
        } finally {
            clearContextSafely();
        }
    }

    private String currentUsername() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated() || "anonymousUser".equals(auth.getPrincipal())) {
            throw new IllegalStateException("Chưa đăng nhập để gắn phiên làm việc CSDL.");
        }
        return auth.getName();
    }

    private void clearContextSafely() {
        try {
            jdbcTemplate.update("EXEC dbo.usp_PhienLamViec_Dat @TenDangNhap = NULL");
        } catch (Exception ignored) {
            // Neu giao dich da rollback/dong ket noi thi bo qua de khong che mat loi goc
        }
    }
}
