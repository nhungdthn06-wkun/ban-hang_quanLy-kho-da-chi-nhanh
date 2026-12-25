package com.dt02.banhang.khodachinhanh.service;

import com.dt02.banhang.khodachinhanh.security.DbSessionRunner;
import java.sql.CallableStatement;
import java.sql.Types;
import org.springframework.jdbc.core.CallableStatementCreator;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/**
 * Nghiep vu Kiem ke kho (UC13): chup ton so -> ghi so thuc te -> gui duyet -> QL kho duyet.
 */
@Service
public class KiemKeService {

    private final JdbcTemplate jdbcTemplate;
    private final DbSessionRunner sessionRunner;

    public KiemKeService(JdbcTemplate jdbcTemplate, DbSessionRunner sessionRunner) {
        this.jdbcTemplate = jdbcTemplate;
        this.sessionRunner = sessionRunner;
    }

    public int taoPhieu(String maKho) {
        return sessionRunner.execute(() -> jdbcTemplate.execute(
                (CallableStatementCreator) con -> {
                    CallableStatement cs = con.prepareCall("{call dbo.usp_KiemKe_Tao(?, ?)}");
                    cs.setString(1, maKho);
                    cs.registerOutParameter(2, Types.INTEGER);
                    return cs;
                },
                (CallableStatement cs) -> {
                    cs.execute();
                    return cs.getInt(2);
                }
        ));
    }

    public void luuSoThucTe(int maPhieuKK, String chiTietJson) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_ChungTu_LuuChiTiet @Loai = N'KK', @MaChungTu = ?, @ChiTietJson = ?",
                maPhieuKK, chiTietJson));
    }

    public void guiDuyet(int maPhieuKK) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update("EXEC dbo.usp_KiemKe_GuiDuyet @MaPhieuKK = ?", maPhieuKK));
    }

    public void duyet(int maPhieuKK, boolean dongY) {
        sessionRunner.executeVoid(() -> jdbcTemplate.update(
                "EXEC dbo.usp_KiemKe_Duyet @MaPhieuKK = ?, @DongY = ?", maPhieuKK, dongY ? 1 : 0));
    }
}
