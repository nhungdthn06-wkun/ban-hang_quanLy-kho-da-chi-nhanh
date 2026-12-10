-- views/R__40_vw_LichSuNhapXuat.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC14: lịch sử biến động tồn kho (sổ GiaoDichTonKho) kèm người thực hiện.
CREATE OR ALTER VIEW dbo.vw_LichSuNhapXuat
AS
SELECT g.MaGiaoDich, g.NgayGiaoDich, g.MaKho, k.MaChiNhanh, g.MaSP, sp.TenSP,
       g.LoaiGiaoDich, g.SoLuongThayDoi, g.SoDuSau, g.MaChungTu,
       g.NguoiThucHien AS MaNVThucHien, tk.TenDangNhap AS NguoiThucHien
FROM dbo.GiaoDichTonKho g
JOIN dbo.Kho k       ON k.MaKho = g.MaKho
JOIN dbo.SanPham sp  ON sp.MaSP = g.MaSP
LEFT JOIN dbo.TaiKhoan tk ON tk.MaNV = g.NguoiThucHien;
GO
