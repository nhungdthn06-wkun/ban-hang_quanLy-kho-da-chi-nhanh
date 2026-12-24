package com.dt02.banhang.khodachinhanh.controller;

import com.dt02.banhang.khodachinhanh.security.DbSessionRunner;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.List;
import java.util.Map;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api")
@Tag(name = "0. Hệ thống & Xác thực", description = "Kiểm tra sức khỏe dịch vụ và thông tin phiên đăng nhập")
public class AuthController {

    private final JdbcTemplate jdbcTemplate;
    private final DbSessionRunner sessionRunner;

    public AuthController(JdbcTemplate jdbcTemplate, DbSessionRunner sessionRunner) {
        this.jdbcTemplate = jdbcTemplate;
        this.sessionRunner = sessionRunner;
    }

    @GetMapping("/health")
    @Operation(summary = "Kiểm tra trạng thái ứng dụng (không cần đăng nhập)")
    public Map<String, Object> health() {
        return Map.of("status", "UP", "service", "DT02-BanHangVaKhoDaChiNhanh");
    }

    @GetMapping("/auth/me")
    @Operation(summary = "Thông tin người dùng đang đăng nhập và phạm vi kho")
    public Map<String, Object> me() {
        return sessionRunner.executeReadOnly(() -> {
            List<Map<String, Object>> user = jdbcTemplate.queryForList(
                    "SELECT nd.MaNV, nv.HoTen, nd.MaVaiTro, nd.MaChiNhanh, nd.TenDangNhap "
                            + "FROM dbo.fn_NguoiDungHienTai() nd JOIN dbo.NhanVien nv ON nv.MaNV = nd.MaNV");
            List<Map<String, Object>> warehouses = jdbcTemplate.queryForList(
                    "SELECT k.MaKho, k.TenKho, k.MaChiNhanh "
                            + "FROM dbo.fn_KhoPhamViHienTai() p JOIN dbo.Kho k ON k.MaKho = p.MaKho ORDER BY k.MaKho");
            return Map.of(
                    "user", user.isEmpty() ? Map.of() : user.getFirst(),
                    "warehouses", warehouses
            );
        });
    }
}
