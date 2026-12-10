-- views/R__41_vw_TongHopChiNhanh.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC17 (Quản trị viên): tổng hợp số kho, số hóa đơn, doanh thu thuần, giá trị tồn theo chi nhánh.
CREATE OR ALTER VIEW dbo.vw_TongHopChiNhanh
AS
SELECT cn.MaChiNhanh, cn.TenChiNhanh,
       (SELECT COUNT(*) FROM dbo.Kho k WHERE k.MaChiNhanh = cn.MaChiNhanh) AS SoKho,
       (SELECT SUM(d.SoHoaDon) FROM dbo.vw_DoanhThuNgay d WHERE d.MaChiNhanh = cn.MaChiNhanh) AS SoHoaDon,
       (SELECT SUM(d.DoanhThuThuan) FROM dbo.vw_DoanhThuNgay d WHERE d.MaChiNhanh = cn.MaChiNhanh) AS DoanhThuThuan,
       (SELECT SUM(g.GiaTriTon) FROM dbo.vw_GiaTriTon g WHERE g.MaChiNhanh = cn.MaChiNhanh) AS GiaTriTon
FROM dbo.ChiNhanh cn;
GO
