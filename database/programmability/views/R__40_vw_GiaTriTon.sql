-- views/R__40_vw_GiaTriTon.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC17: giá trị tồn = số lượng tồn x đơn giá nhập của lần nhập gần nhất đã duyệt.
CREATE OR ALTER VIEW dbo.vw_GiaTriTon
AS
SELECT t.MaKho, k.MaChiNhanh, t.MaSP, t.SoLuongTon,
       gn.DonGiaNhap AS DonGiaNhapGanNhat,
       t.SoLuongTon * ISNULL(gn.DonGiaNhap, 0) AS GiaTriTon
FROM dbo.TonKho t
JOIN dbo.Kho k ON k.MaKho = t.MaKho
OUTER APPLY (
    SELECT TOP (1) ct.DonGiaNhap
    FROM dbo.ChiTietPhieuNhap ct
    JOIN dbo.PhieuNhap pn ON pn.MaPhieuNhap = ct.MaPhieuNhap
    WHERE ct.MaSP = t.MaSP AND pn.TrangThai = N'HOAN_TAT'
    ORDER BY pn.NgayDuyet DESC, pn.MaPhieuNhap DESC) gn;
GO
