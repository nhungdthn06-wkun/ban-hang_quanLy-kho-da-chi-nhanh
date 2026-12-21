-- functions/R__10_fn_KhoPhamViHienTai.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Các kho mà người đang đăng nhập được xem. Mọi view báo cáo / tra cứu đều lọc qua hàm này.
CREATE OR ALTER FUNCTION dbo.fn_KhoPhamViHienTai()
RETURNS TABLE
AS
RETURN
    SELECT MaKho FROM dbo.fn_KhoDuocXem(TRY_CAST(SESSION_CONTEXT(N'MaNV') AS INT));
GO
