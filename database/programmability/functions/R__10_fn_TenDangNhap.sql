-- functions/R__10_fn_TenDangNhap.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Tên đăng nhập để ghi vào NhatKyKiemToan.NguoiThucHien.
-- Không có nhân viên (DBA chạy tay, Flyway nạp seed) thì ghi tên login SQL Server để vẫn truy được người làm.
CREATE OR ALTER FUNCTION dbo.fn_TenDangNhap(@MaNV INT)
RETURNS NVARCHAR(50)
AS
BEGIN
    DECLARE @Ten NVARCHAR(50) = (SELECT TenDangNhap FROM dbo.TaiKhoan WHERE MaNV = @MaNV);
    RETURN COALESCE(@Ten, LEFT(SUSER_SNAME(), 50));
END;
GO
