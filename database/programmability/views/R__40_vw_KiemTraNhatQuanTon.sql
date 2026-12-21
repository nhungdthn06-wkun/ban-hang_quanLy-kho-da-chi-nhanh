-- views/R__40_vw_KiemTraNhatQuanTon.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- DÀNH CHO DBA / KIỂM THỬ (không cấp cho ứng dụng): TonKho phải khớp số dư cuối trong sổ GiaoDichTonKho.
-- Kết quả đúng là 0 dòng.
CREATE OR ALTER VIEW dbo.vw_KiemTraNhatQuanTon
AS
SELECT t.MaSP, t.MaKho, t.SoLuongTon, cuoi.SoDuSau AS SoDuTheoSo
FROM dbo.TonKho t
OUTER APPLY (SELECT TOP (1) g.SoDuSau FROM dbo.GiaoDichTonKho g
             WHERE g.MaSP = t.MaSP AND g.MaKho = t.MaKho
             ORDER BY g.NgayGiaoDich DESC, g.MaGiaoDich DESC) cuoi
WHERE cuoi.SoDuSau IS NULL OR cuoi.SoDuSau <> t.SoLuongTon;
GO
