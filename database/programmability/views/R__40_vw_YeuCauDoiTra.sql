-- views/R__40_vw_YeuCauDoiTra.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC16: yêu cầu hủy / đổi trả (mỗi dòng là một sản phẩm của yêu cầu) trong phạm vi kho.
CREATE OR ALTER VIEW dbo.vw_YeuCauDoiTra
AS
SELECT y.MaYeuCau, y.MaHoaDon, h.SoHoaDon, h.MaKho, k.MaChiNhanh, y.LoaiYeuCau, y.TrangThai, y.LyDo,
       y.NguoiYeuCau, y.NguoiDuyet, y.NgayYeuCau, y.NgayDuyet,
       ct.MaSP, ct.SoLuongTra, cthd.DonGiaBan, ct.SoLuongTra * cthd.DonGiaBan AS TienHoan
FROM dbo.YeuCauHuyDoiTra y
JOIN dbo.HoaDon h ON h.MaHoaDon = y.MaHoaDon
JOIN dbo.Kho k    ON k.MaKho = h.MaKho
JOIN dbo.ChiTietDoiTra ct   ON ct.MaYeuCau = y.MaYeuCau
JOIN dbo.ChiTietHoaDon cthd ON cthd.MaHoaDon = ct.MaHoaDon AND cthd.MaSP = ct.MaSP
WHERE h.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai());
GO
