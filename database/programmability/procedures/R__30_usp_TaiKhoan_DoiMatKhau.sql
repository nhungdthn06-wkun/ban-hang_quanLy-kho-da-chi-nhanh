-- procedures/R__30_usp_TaiKhoan_DoiMatKhau.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC01: người dùng tự đổi mật khẩu. Backend đã kiểm mật khẩu cũ bằng BCrypt và băm mật khẩu mới;
-- CSDL chỉ nhận chuỗi băm. Chỉ đổi được tài khoản của CHÍNH người trong phiên.
CREATE OR ALTER PROCEDURE dbo.usp_TaiKhoan_DoiMatKhau
    @MatKhauBamMoi NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai();
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF @MatKhauBamMoi IS NULL OR LEN(@MatKhauBamMoi) < 40
        THROW 50033, N'Mật khẩu phải được băm (BCrypt) ở backend trước khi lưu.', 1;
    UPDATE dbo.TaiKhoan SET MatKhauBam = @MatKhauBamMoi WHERE MaNV = @Nguoi;
END;
GO
