-- procedures/R__30_usp_PhienLamViec_Dat.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Sau khi đăng nhập thành công (và trước mỗi yêu cầu nếu dùng connection pool),
-- ứng dụng gọi thủ tục này để CSDL biết ai đang thao tác: view phạm vi (BR09) và nhật ký (BR10) dùng giá trị này.
CREATE OR ALTER PROCEDURE dbo.usp_PhienLamViec_Dat
    @MaNV INT
AS
BEGIN
    SET NOCOUNT ON;
    IF @MaNV IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.NhanVien WHERE MaNV = @MaNV AND TrangThai = 1)
        THROW 50020, N'Nhân viên không tồn tại hoặc đã ngừng hoạt động.', 1;
    EXEC sys.sp_set_session_context @key = N'MaNV', @value = @MaNV;
END;
GO
