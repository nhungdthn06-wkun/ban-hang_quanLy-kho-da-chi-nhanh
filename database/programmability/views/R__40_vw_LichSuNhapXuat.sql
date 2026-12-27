-- views/R__40_vw_LichSuNhapXuat.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC14: lịch sử nhập / xuất / điều chuyển / bán / kiểm kê (sổ GiaoDichTonKho) kèm người thực hiện.
-- Điều chuyển có 2 dòng: DIEU_CHUYEN_RA ở kho xuất và DIEU_CHUYEN_VAO ở kho nhận (cùng MaChungTu).
CREATE OR ALTER VIEW dbo.vw_LichSuNhapXuat
AS
SELECT g.MaGiaoDich, g.NgayGiaoDich, g.MaKho, k.MaChiNhanh, g.MaSP, sp.TenSP,
       g.LoaiGiaoDich, g.SoLuongThayDoi, g.SoDuSau, g.MaChungTu,
       g.NguoiThucHien AS MaNVThucHien, tk.TenDangNhap AS NguoiThucHien
FROM dbo.GiaoDichTonKho g
JOIN dbo.Kho k       ON k.MaKho = g.MaKho
JOIN dbo.SanPham sp  ON sp.MaSP = g.MaSP
LEFT JOIN dbo.TaiKhoan tk ON tk.MaNV = g.NguoiThucHien
WHERE g.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai());
GO
