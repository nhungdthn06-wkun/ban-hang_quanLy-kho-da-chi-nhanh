-- procedures/R__30_usp_DangNhap_LayThongTin.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC01: BƯỚC 1 của đăng nhập. Backend gọi để lấy MatKhauBam rồi tự so khớp BCrypt
-- (CSDL không bao giờ nhận mật khẩu gốc). Tài khoản hoặc nhân viên bị khóa thì không trả dòng nào.
-- Kết quả này chỉ dùng trong backend, không trả MatKhauBam ra giao diện.
CREATE OR ALTER PROCEDURE dbo.usp_DangNhap_LayThongTin
    @TenDangNhap NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT tk.MaTaiKhoan, tk.TenDangNhap, tk.MatKhauBam,
           nv.MaNV, nv.HoTen, nv.MaVaiTro, vt.TenVaiTro, nv.MaChiNhanh
    FROM dbo.TaiKhoan tk
    JOIN dbo.NhanVien nv ON nv.MaNV = tk.MaNV
    JOIN dbo.VaiTro vt ON vt.MaVaiTro = nv.MaVaiTro
    WHERE tk.TenDangNhap = @TenDangNhap AND tk.TrangThai = 1 AND nv.TrangThai = 1;
END;
GO
