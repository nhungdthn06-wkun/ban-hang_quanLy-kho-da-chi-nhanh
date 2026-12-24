package com.dt02.banhang.khodachinhanh.service;

import com.dt02.banhang.khodachinhanh.security.DbSessionRunner;
import java.sql.CallableStatement;
import java.sql.Types;
import org.springframework.jdbc.core.CallableStatementCreator;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/**
 * Nghiep vu 2 (Nhap kho) & Nghiep vu 3 (Xuat kho khac).
 */
@Service
public class PhieuKhoService {

    private final JdbcTemplate jdbcTemplate;
    private final DbSessionRunner sessionRunner;

    public PhieuKhoService(JdbcTemplate jdbcTemplate, DbSessionRunner sessionRunner) {
        this.jdbcTemplate = jdbcTemplate;
        this.sessionRunner = sessionRunner;
    }

    public int taoPhieuNhap(String maKho, String maNCC) {
        return sessionRunner.execute(() -> jdbcTemplate.execute(
                (CallableStatementCreator) con -> {
                    CallableStatement cs = con.prepareCall("{call dbo.usp_PhieuNhap_Tao(?, ?, ?)}");
                    cs.setString(1, maKho);
                    cs.setString(2, maNCC);
                    cs.registerOutParameter(3, Types.INTEGER);
                    return cs;
                },
                (CallableStatement cs) -> {
                    cs.execute();
                    return cs.getInt(3);
                }
        ));
    }

    public void luuChiTiet(String loaiPhieu, int maPhieu, String chiTietJson) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_ChungTu_LuuChiTiet @LoaiPhieu = ?, @MaPhieu = ?, @ChiTietJson = ?",
                loaiPhieu, maPhieu, chiTietJson));
    }

    public void guiDuyetPhieuNhap(int maPhieu) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update("EXEC dbo.usp_PhieuNhap_GuiDuyet @MaPhieuNhap = ?", maPhieu));
    }

    public void duyetPhieuNhap(int maPhieu, boolean dongY) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_PhieuNhap_Duyet @MaPhieuNhap = ?, @DongY = ?", maPhieu, dongY ? 1 : 0));
    }

    public int taoPhieuXuat(String maKho, String loaiXuat, String maNCC) {
        return sessionRunner.execute(() -> jdbcTemplate.execute(
                (CallableStatementCreator) con -> {
                    CallableStatement cs = con.prepareCall("{call dbo.usp_PhieuXuat_Tao(?, ?, ?, ?)}");
                    cs.setString(1, maKho);
                    cs.setString(2, loaiXuat);
                    if (maNCC == null || maNCC.isBlank()) {
                        cs.setNull(3, Types.NVARCHAR);
                    } else {
                        cs.setString(3, maNCC);
                    }
                    cs.registerOutParameter(4, Types.INTEGER);
                    return cs;
                },
                (CallableStatement cs) -> {
                    cs.execute();
                    return cs.getInt(4);
                }
        ));
    }

    public void guiDuyetPhieuXuat(int maPhieu) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update("EXEC dbo.usp_PhieuXuat_GuiDuyet @MaPhieuXuat = ?", maPhieu));
    }

    public void duyetPhieuXuat(int maPhieu, boolean dongY) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_PhieuXuat_Duyet @MaPhieuXuat = ?, @DongY = ?", maPhieu, dongY ? 1 : 0));
    }

    public void huyChungTu(String loaiPhieu, int maPhieu) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_ChungTu_Huy @LoaiPhieu = ?, @MaPhieu = ?", loaiPhieu, maPhieu));
    }
}
