-- functions/R__10_fn_MaNVHienTai.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Mã nhân viên đang thao tác. Ứng dụng đặt sau khi đăng nhập (xem usp_PhienLamViec_Dat):
--   EXEC sp_set_session_context @key = N'MaNV', @value = 5;
CREATE OR ALTER FUNCTION dbo.fn_MaNVHienTai()
RETURNS INT
AS
BEGIN
    RETURN TRY_CAST(SESSION_CONTEXT(N'MaNV') AS INT);
END;
GO
