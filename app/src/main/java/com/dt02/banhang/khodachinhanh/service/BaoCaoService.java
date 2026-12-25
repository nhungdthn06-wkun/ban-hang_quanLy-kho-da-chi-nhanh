package com.dt02.banhang.khodachinhanh.service;

import com.dt02.banhang.khodachinhanh.security.DbSessionRunner;
import java.util.List;
import java.util.Map;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/**
 * Nghiep vu 6: Bao cao ton kho, doanh thu, canh bao, phieu cho duyet va nhat ky kiem toan (loc pham vi BR09).
 */
@Service
public class BaoCaoService {

    private final JdbcTemplate jdbcTemplate;
    private final DbSessionRunner sessionRunner;

    public BaoCaoService(JdbcTemplate jdbcTemplate, DbSessionRunner sessionRunner) {
        this.jdbcTemplate = jdbcTemplate;
        this.sessionRunner = sessionRunner;
    }

    public List<Map<String, Object>> tonKhoChiTiet(String maKho) {
        return sessionRunner.executeReadOnly(() -> {
            if (maKho == null || maKho.isBlank()) {
                return jdbcTemplate.queryForList("SELECT * FROM dbo.vw_TonKhoChiTiet ORDER BY MaKho, MaSP");
            }
            return jdbcTemplate.queryForList(
                    "SELECT * FROM dbo.vw_TonKhoChiTiet WHERE MaKho = ? ORDER BY MaSP", maKho);
        });
    }

    public List<Map<String, Object>> canhBaoSapHet(String maKho) {
        return sessionRunner.executeReadOnly(() -> {
            if (maKho == null || maKho.isBlank()) {
                return jdbcTemplate.queryForList("SELECT * FROM dbo.vw_CanhBaoSapHet ORDER BY SoLuongTon");
            }
            return jdbcTemplate.queryForList(
                    "SELECT * FROM dbo.vw_CanhBaoSapHet WHERE MaKho = ? ORDER BY SoLuongTon", maKho);
        });
    }

    public List<Map<String, Object>> phieuChoDuyet() {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT * FROM dbo.vw_PhieuChoDuyet ORDER BY NgayLap"));
    }

    public List<Map<String, Object>> tongHopChiNhanh() {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT * FROM dbo.vw_TongHopChiNhanh ORDER BY DoanhThuThuan DESC"));
    }

    public List<Map<String, Object>> nhapXuatTonThang(String maKho) {
        return sessionRunner.executeReadOnly(() -> {
            if (maKho == null || maKho.isBlank()) {
                return jdbcTemplate.queryForList(
                        "SELECT TOP (100) * FROM dbo.vw_NhapXuatTon_Thang ORDER BY Thang DESC, MaKho, MaSP");
            }
            return jdbcTemplate.queryForList(
                    "SELECT * FROM dbo.vw_NhapXuatTon_Thang WHERE MaKho = ? ORDER BY Thang DESC, MaSP", maKho);
        });
    }

    public List<Map<String, Object>> hangChamLuanChuyen(String maKho) {
        return sessionRunner.executeReadOnly(() -> {
            if (maKho == null || maKho.isBlank()) {
                return jdbcTemplate.queryForList(
                        "SELECT TOP (50) * FROM dbo.vw_HangChamLuanChuyen ORDER BY SoNgayKhongBan DESC");
            }
            return jdbcTemplate.queryForList(
                    "SELECT * FROM dbo.vw_HangChamLuanChuyen WHERE MaKho = ? ORDER BY SoNgayKhongBan DESC", maKho);
        });
    }

    public List<Map<String, Object>> nhatKyKiemToan() {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT TOP (100) * FROM dbo.vw_NhatKyKiemToan ORDER BY MaNhatKy DESC"));
    }

    public List<Map<String, Object>> dsChungTu(String loaiPhieu) {
        return sessionRunner.executeReadOnly(() -> {
            if (loaiPhieu == null || loaiPhieu.isBlank()) {
                return jdbcTemplate.queryForList("SELECT TOP (100) * FROM dbo.vw_ChungTu ORDER BY NgayLap DESC");
            }
            return jdbcTemplate.queryForList(
                    "SELECT TOP (100) * FROM dbo.vw_ChungTu WHERE LoaiPhieu = ? ORDER BY NgayLap DESC",
                    loaiPhieu.toUpperCase());
        });
    }

    public List<Map<String, Object>> chiTietChungTu(String loaiPhieu, int maPhieu) {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT * FROM dbo.vw_ChungTu_ChiTiet WHERE LoaiPhieu = ? AND MaPhieu = ?",
                loaiPhieu.toUpperCase(), maPhieu));
    }

    public List<Map<String, Object>> lichSuNhapXuat(String maKho, String maSP) {
        return sessionRunner.executeReadOnly(() -> {
            if (maKho != null && !maKho.isBlank() && maSP != null && !maSP.isBlank()) {
                return jdbcTemplate.queryForList(
                        "SELECT TOP (100) * FROM dbo.vw_LichSuNhapXuat WHERE MaKho = ? AND MaSP = ? ORDER BY MaGiaoDich DESC",
                        maKho, maSP);
            }
            if (maKho != null && !maKho.isBlank()) {
                return jdbcTemplate.queryForList(
                        "SELECT TOP (100) * FROM dbo.vw_LichSuNhapXuat WHERE MaKho = ? ORDER BY MaGiaoDich DESC",
                        maKho);
            }
            return jdbcTemplate.queryForList(
                    "SELECT TOP (100) * FROM dbo.vw_LichSuNhapXuat ORDER BY MaGiaoDich DESC");
        });
    }

    public List<Map<String, Object>> doanhThuNgay(int soNgay) {
        int days = Math.max(1, Math.min(soNgay, 365));
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT * FROM dbo.vw_DoanhThuNgay "
                        + "WHERE Ngay >= DATEADD(DAY, -?, CAST(SYSDATETIME() AS DATE)) "
                        + "ORDER BY Ngay DESC, MaKho",
                days));
    }

    public List<Map<String, Object>> dsYeuCauDoiTra() {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT TOP (100) * FROM dbo.vw_YeuCauDoiTra ORDER BY MaYeuCau DESC"));
    }
}
