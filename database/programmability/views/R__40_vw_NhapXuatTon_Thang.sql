-- views/R__40_vw_NhapXuatTon_Thang.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC17 (Quản lý kho): tổng tăng, tổng giảm và thay đổi ròng theo tháng, kho, sản phẩm.
CREATE OR ALTER VIEW dbo.vw_NhapXuatTon_Thang
AS
SELECT DATEFROMPARTS(YEAR(g.NgayGiaoDich), MONTH(g.NgayGiaoDich), 1) AS Thang,
       g.MaKho, g.MaSP,
       SUM(CASE WHEN g.SoLuongThayDoi > 0 THEN g.SoLuongThayDoi ELSE 0 END)  AS TongTang,
       SUM(CASE WHEN g.SoLuongThayDoi < 0 THEN -g.SoLuongThayDoi ELSE 0 END) AS TongGiam,
       SUM(g.SoLuongThayDoi) AS ThayDoiRong
FROM dbo.GiaoDichTonKho g
GROUP BY DATEFROMPARTS(YEAR(g.NgayGiaoDich), MONTH(g.NgayGiaoDich), 1), g.MaKho, g.MaSP;
GO
