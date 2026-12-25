-- views/R__40_vw_NguoiDungTaiKhoan.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC02, UC03: danh sách nhân viên và tài khoản cho màn hình Quản trị viên (chỉ QUAN_TRI thấy dữ liệu).
-- KHÔNG trả cột MatKhauBam.
CREATE OR ALTER VIEW dbo.vw_NguoiDungTaiKhoan
AS
SELECT nv.MaNV, nv.HoTen, nv.GioiTinh, nv.MaVaiTro, vt.TenVaiTro,
       nv.MaChiNhanh, cn.TenChiNhanh, nv.TrangThai AS NhanVienHoatDong,
       tk.MaTaiKhoan, tk.TenDangNhap, tk.TrangThai AS TaiKhoanHoatDong,
       (SELECT STRING_AGG(CONCAT(pc.MaKho, N':', pc.LoaiPhanCong), N', ')
        FROM dbo.PhanCongKho pc WHERE pc.MaNV = nv.MaNV) AS KhoPhanCong
FROM dbo.NhanVien nv
JOIN dbo.VaiTro vt        ON vt.MaVaiTro = nv.MaVaiTro
LEFT JOIN dbo.ChiNhanh cn ON cn.MaChiNhanh = nv.MaChiNhanh
LEFT JOIN dbo.TaiKhoan tk ON tk.MaNV = nv.MaNV
WHERE EXISTS (SELECT 1 FROM dbo.fn_NguoiDungHienTai() u WHERE u.MaVaiTro = N'QUAN_TRI');
GO
