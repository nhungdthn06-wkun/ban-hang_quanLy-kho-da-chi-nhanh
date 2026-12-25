package com.dt02.banhang.khodachinhanh.service;

import com.dt02.banhang.khodachinhanh.security.DbSessionRunner;
import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Types;
import java.util.List;
import java.util.Map;
import org.springframework.jdbc.core.CallableStatementCreator;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/**
 * Nghiep vu 5: Ban hang (chong am ton dong thoi BR01) va Huy/Doi tra (UC15, UC16).
 */
@Service
public class BanHangService {

    private final JdbcTemplate jdbcTemplate;
    private final DbSessionRunner sessionRunner;

    public BanHangService(JdbcTemplate jdbcTemplate, DbSessionRunner sessionRunner) {
        this.jdbcTemplate = jdbcTemplate;
        this.sessionRunner = sessionRunner;
    }

    public int taoHoaDon(String maKho, int maKH) {
        return sessionRunner.execute(() -> jdbcTemplate.execute(
                (CallableStatementCreator) con -> {
                    CallableStatement cs = con.prepareCall("{call dbo.usp_HoaDon_Tao(?, ?, ?)}");
                    cs.setString(1, maKho);
                    cs.setInt(2, maKH);
                    cs.registerOutParameter(3, Types.INTEGER);
                    return cs;
                },
                (CallableStatement cs) -> {
                    cs.execute();
                    return cs.getInt(3);
                }
        ));
    }

    public void themSanPham(int maHoaDon, String maSP, BigDecimal soLuong) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_HoaDon_ThemSanPham @MaHoaDon = ?, @MaSP = ?, @SoLuong = ?",
                maHoaDon, maSP, soLuong));
    }

    public void xoaSanPham(int maHoaDon, String maSP) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_HoaDon_XoaSanPham @MaHoaDon = ?, @MaSP = ?", maHoaDon, maSP));
    }

    public void thanhToan(int maHoaDon, String hinhThucThanhToan) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_HoaDon_ThanhToan @MaHoaDon = ?, @HinhThucThanhToan = ?",
                maHoaDon, hinhThucThanhToan));
    }

    public void xoaNhap(int maHoaDon) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update("EXEC dbo.usp_HoaDon_XoaNhap @MaHoaDon = ?", maHoaDon));
    }

    public List<Map<String, Object>> dsHoaDon() {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT TOP (50) * FROM dbo.vw_HoaDon ORDER BY MaHoaDon DESC"));
    }

    public List<Map<String, Object>> chiTietHoaDon(int maHoaDon) {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT * FROM dbo.vw_HoaDon_ChiTiet WHERE MaHoaDon = ?", maHoaDon));
    }

    public int taoYeuCauDoiTra(int maHoaDon, String loaiYeuCau, String lyDo, String chiTietJson) {
        return sessionRunner.execute(() -> jdbcTemplate.execute(
                (CallableStatementCreator) con -> {
                    CallableStatement cs = con.prepareCall("{call dbo.usp_YeuCau_Tao(?, ?, ?, ?, ?)}");
                    cs.setInt(1, maHoaDon);
                    cs.setString(2, loaiYeuCau);
                    cs.setString(3, lyDo);
                    if (chiTietJson == null || chiTietJson.isBlank()) {
                        cs.setNull(4, Types.NVARCHAR);
                    } else {
                        cs.setString(4, chiTietJson);
                    }
                    cs.registerOutParameter(5, Types.INTEGER);
                    return cs;
                },
                (CallableStatement cs) -> {
                    cs.execute();
                    return cs.getInt(5);
                }
        ));
    }

    public void duyetYeuCauDoiTra(int maYeuCau, boolean dongY) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_YeuCau_Duyet @MaYeuCau = ?, @DongY = ?", maYeuCau, dongY ? 1 : 0));
    }
}
