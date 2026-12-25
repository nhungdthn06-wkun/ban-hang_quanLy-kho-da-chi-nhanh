-- views/R__40_vw_DoanhThuNgay.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC17: doanh thu theo ngày thanh toán, kho, chi nhánh, nhân viên bán (lọc phạm vi kho, BR09).
-- Doanh thu thuần = tổng hóa đơn - tiền hàng hủy/đổi trả ĐÃ DUYỆT (theo đơn giá bán đã chốt trên hóa đơn).
CREATE OR ALTER VIEW dbo.vw_DoanhThuNgay
AS
SELECT CAST(h.NgayThanhToan AS DATE) AS Ngay, h.MaKho, k.MaChiNhanh, h.NguoiLap AS MaNVBan,
       COUNT(*)                         AS SoHoaDon,
       SUM(h.TongTien)                  AS DoanhThuGop,
       SUM(ISNULL(tra.GiaTriTra, 0))    AS GiaTriTra,
       SUM(h.TongTien - ISNULL(tra.GiaTriTra, 0)) AS DoanhThuThuan
FROM dbo.HoaDon h
JOIN dbo.Kho k ON k.MaKho = h.MaKho
OUTER APPLY (
    SELECT SUM(ct.SoLuongTra * cthd.DonGiaBan) AS GiaTriTra
    FROM dbo.YeuCauHuyDoiTra y
    JOIN dbo.ChiTietDoiTra ct   ON ct.MaYeuCau = y.MaYeuCau
    JOIN dbo.ChiTietHoaDon cthd ON cthd.MaHoaDon = ct.MaHoaDon AND cthd.MaSP = ct.MaSP
    WHERE y.MaHoaDon = h.MaHoaDon AND y.TrangThai = N'DA_DUYET') tra
WHERE h.TrangThai <> N'NHAP'
  AND h.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai())
GROUP BY CAST(h.NgayThanhToan AS DATE), h.MaKho, k.MaChiNhanh, h.NguoiLap;
GO
