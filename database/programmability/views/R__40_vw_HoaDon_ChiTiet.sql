-- views/R__40_vw_HoaDon_ChiTiet.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Dòng hóa đơn kèm số lượng đã trả (yêu cầu ĐÃ DUYỆT) và số lượng còn được trả - dùng cho màn hình đổi trả.
CREATE OR ALTER VIEW dbo.vw_HoaDon_ChiTiet
AS
SELECT ct.MaHoaDon, h.SoHoaDon, h.MaKho, ct.MaSP, sp.TenSP, ct.SoLuong, ct.DonGiaBan, ct.ThanhTien,
       ISNULL(tra.SL, 0) AS SoLuongDaTra, ct.SoLuong - ISNULL(tra.SL, 0) AS SoLuongConDuocTra
FROM dbo.ChiTietHoaDon ct
JOIN dbo.HoaDon h   ON h.MaHoaDon = ct.MaHoaDon
JOIN dbo.SanPham sp ON sp.MaSP = ct.MaSP
OUTER APPLY (SELECT SUM(dt.SoLuongTra) AS SL
             FROM dbo.ChiTietDoiTra dt JOIN dbo.YeuCauHuyDoiTra y ON y.MaYeuCau = dt.MaYeuCau
             WHERE dt.MaHoaDon = ct.MaHoaDon AND dt.MaSP = ct.MaSP AND y.TrangThai = N'DA_DUYET') tra
WHERE h.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai());
GO
