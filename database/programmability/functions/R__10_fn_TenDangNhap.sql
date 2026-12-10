-- functions/R__10_fn_TenDangNhap.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Tên đăng nhập của một nhân viên, dùng khi ghi NhatKyKiemToan (BR10).
-- Nếu nhân viên chưa có tài khoản hoặc @MaNV NULL thì lấy tên login SQL Server.
CREATE OR ALTER FUNCTION dbo.fn_TenDangNhap(@MaNV INT)
RETURNS NVARCHAR(50)
AS
BEGIN
    DECLARE @Ten NVARCHAR(50) = (SELECT TenDangNhap FROM dbo.TaiKhoan WHERE MaNV = @MaNV);
    RETURN COALESCE(@Ten, LEFT(SUSER_SNAME(), 50));
END;
GO
