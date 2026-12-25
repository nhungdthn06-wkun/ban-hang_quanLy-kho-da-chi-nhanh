-- views/R__41_vw_TongHopChiNhanh.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC17 (Quản trị viên: mọi chi nhánh, QL chi nhánh: chi nhánh của mình): số kho, số mặt hàng còn tồn,
-- tổng số lượng tồn, số mặt hàng sắp hết, số hóa đơn và doanh thu thuần. Không có giá trị tồn bằng tiền.
CREATE OR ALTER VIEW dbo.vw_TongHopChiNhanh
AS
SELECT cn.MaChiNhanh, cn.TenChiNhanh,
       (SELECT COUNT(*) FROM dbo.Kho k WHERE k.MaChiNhanh = cn.MaChiNhanh AND k.TrangThai = 1) AS SoKho,
       (SELECT COUNT(*) FROM dbo.vw_TonKhoChiTiet t WHERE t.MaChiNhanh = cn.MaChiNhanh AND t.SoLuongTon > 0) AS SoDongTonConHang,
       (SELECT SUM(t.SoLuongTon) FROM dbo.vw_TonKhoChiTiet t WHERE t.MaChiNhanh = cn.MaChiNhanh) AS TongSoLuongTon,
       (SELECT COUNT(*) FROM dbo.vw_CanhBaoSapHet c WHERE c.MaChiNhanh = cn.MaChiNhanh) AS SoDongSapHet,
       (SELECT SUM(d.SoHoaDon) FROM dbo.vw_DoanhThuNgay d WHERE d.MaChiNhanh = cn.MaChiNhanh) AS SoHoaDon,
       (SELECT SUM(d.DoanhThuThuan) FROM dbo.vw_DoanhThuNgay d WHERE d.MaChiNhanh = cn.MaChiNhanh) AS DoanhThuThuan
FROM dbo.ChiNhanh cn
WHERE EXISTS (SELECT 1 FROM dbo.fn_NguoiDungHienTai() u
              WHERE u.MaVaiTro = N'QUAN_TRI'
                 OR (u.MaVaiTro = N'QL_CHI_NHANH' AND u.MaChiNhanh = cn.MaChiNhanh));
GO
