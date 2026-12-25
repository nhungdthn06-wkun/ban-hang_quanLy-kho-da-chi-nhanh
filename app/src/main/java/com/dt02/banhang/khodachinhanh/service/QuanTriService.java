package com.dt02.banhang.khodachinhanh.service;

import com.dt02.banhang.khodachinhanh.security.DbSessionRunner;
import java.util.List;
import java.util.Map;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

/**
 * Quan tri he thong (UC01-UC06): nguoi dung/tai khoan, khoa/mo tai khoan, doi mat khau, tham so he thong.
 */
@Service
public class QuanTriService {

    private final JdbcTemplate jdbcTemplate;
    private final DbSessionRunner sessionRunner;
    private final PasswordEncoder passwordEncoder;

    public QuanTriService(
            JdbcTemplate jdbcTemplate,
            DbSessionRunner sessionRunner,
            PasswordEncoder passwordEncoder
    ) {
        this.jdbcTemplate = jdbcTemplate;
        this.sessionRunner = sessionRunner;
        this.passwordEncoder = passwordEncoder;
    }

    public List<Map<String, Object>> dsNguoiDungTaiKhoan() {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT * FROM dbo.vw_NguoiDungTaiKhoan ORDER BY MaNV"));
    }

    public void capNhatTrangThaiTaiKhoan(String tenDangNhap, boolean hoatDong) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "UPDATE dbo.TaiKhoan SET TrangThai = ? WHERE TenDangNhap = ?",
                hoatDong ? 1 : 0, tenDangNhap));
    }

    public void doiMatKhau(String matKhauMoi) {
        String hashMoi = passwordEncoder.encode(matKhauMoi);
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_TaiKhoan_DoiMatKhau @MatKhauBamMoi = ?", hashMoi));
    }

    public List<Map<String, Object>> dsThamSo() {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT TenThamSo, GiaTri, MoTa FROM dbo.ThamSoHeThong ORDER BY TenThamSo"));
    }

    public void capNhatThamSo(String tenThamSo, String giaTri) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "UPDATE dbo.ThamSoHeThong SET GiaTri = ? WHERE TenThamSo = ?", giaTri, tenThamSo));
    }

    public void datLaiMatKhau(String tenDangNhap, String matKhauMoi) {
        String hashMoi = passwordEncoder.encode(matKhauMoi);
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "UPDATE dbo.TaiKhoan SET MatKhauBam = ? WHERE TenDangNhap = ?", hashMoi, tenDangNhap));
    }

    public List<Map<String, Object>> dsPhanCong() {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT pc.MaNV, nv.HoTen, nv.MaVaiTro, vt.TenVaiTro, pc.MaKho, k.TenKho, "
                        + "pc.LoaiPhanCong, pc.NgayPhanCong "
                        + "FROM dbo.PhanCongKho pc "
                        + "JOIN dbo.NhanVien nv ON nv.MaNV = pc.MaNV "
                        + "JOIN dbo.VaiTro vt ON vt.MaVaiTro = nv.MaVaiTro "
                        + "JOIN dbo.Kho k ON k.MaKho = pc.MaKho "
                        + "ORDER BY pc.MaKho, pc.LoaiPhanCong DESC, nv.MaNV"));
    }

    public void themPhanCong(int maNV, String maKho, String loaiPhanCong) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "INSERT INTO dbo.PhanCongKho (MaNV, MaKho, LoaiPhanCong) VALUES (?, ?, ?)",
                maNV, maKho, loaiPhanCong));
    }
}
