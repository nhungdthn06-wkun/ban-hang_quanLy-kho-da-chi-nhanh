-- views/R__40_vw_HoaDon.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC15, UC16: danh sách hóa đơn trong phạm vi kho của người đang đăng nhập.
CREATE OR ALTER VIEW dbo.vw_HoaDon
AS
SELECT h.MaHoaDon, h.SoHoaDon, h.MaKho, k.MaChiNhanh, h.MaKH, kh.HoTen AS TenKhachHang,
       h.NguoiLap, nv.HoTen AS TenNguoiLap, h.TongTien, h.TrangThai,
       h.NgayLap, h.NgayThanhToan, h.HinhThucThanhToan
FROM dbo.HoaDon h
JOIN dbo.Kho k        ON k.MaKho = h.MaKho
JOIN dbo.KhachHang kh ON kh.MaKH = h.MaKH
JOIN dbo.NhanVien nv  ON nv.MaNV = h.NguoiLap
WHERE h.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai());
GO
