package com.dt02.banhang.khodachinhanh.service;

import com.dt02.banhang.khodachinhanh.security.DbSessionRunner;
import java.sql.CallableStatement;
import java.sql.Types;
import org.springframework.jdbc.core.CallableStatementCreator;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/**
 * Nghiep vu 4: Dieu chuyen kho 2 buoc (trong tam DT02 - BR06).
 */
@Service
public class DieuChuyenService {

    private final JdbcTemplate jdbcTemplate;
    private final DbSessionRunner sessionRunner;

    public DieuChuyenService(JdbcTemplate jdbcTemplate, DbSessionRunner sessionRunner) {
        this.jdbcTemplate = jdbcTemplate;
        this.sessionRunner = sessionRunner;
    }

    public int taoPhieu(String maKhoXuat, String maKhoNhan) {
        return sessionRunner.execute(() -> jdbcTemplate.execute(
                (CallableStatementCreator) con -> {
                    CallableStatement cs = con.prepareCall("{call dbo.usp_DieuChuyen_Tao(?, ?, ?)}");
                    cs.setString(1, maKhoXuat);
                    cs.setString(2, maKhoNhan);
                    cs.registerOutParameter(3, Types.INTEGER);
                    return cs;
                },
                (CallableStatement cs) -> {
                    cs.execute();
                    return cs.getInt(3);
                }
        ));
    }

    public void luuChiTiet(int maPhieuDC, String chiTietJson) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_ChungTu_LuuChiTiet @LoaiPhieu = N'DC', @MaPhieu = ?, @ChiTietJson = ?",
                maPhieuDC, chiTietJson));
    }

    public void guiDuyet(int maPhieuDC) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update("EXEC dbo.usp_DieuChuyen_GuiDuyet @MaPhieuDC = ?", maPhieuDC));
    }

    public void duyet(int maPhieuDC, boolean dongY) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_DieuChuyen_Duyet @MaPhieuDC = ?, @DongY = ?", maPhieuDC, dongY ? 1 : 0));
    }

    public void xuatHang(int maPhieuDC) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update("EXEC dbo.usp_DieuChuyen_XuatHang @MaPhieuDC = ?", maPhieuDC));
    }

    public void nhanHang(int maPhieuDC, String chiTietJson) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_DieuChuyen_NhanHang @MaPhieuDC = ?, @ChiTietJson = ?", maPhieuDC, chiTietJson));
    }
}
