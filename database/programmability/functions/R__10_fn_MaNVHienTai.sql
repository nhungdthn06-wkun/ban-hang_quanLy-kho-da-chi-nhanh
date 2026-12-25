-- functions/R__10_fn_MaNVHienTai.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Mã nhân viên của phiên đã xác thực (NULL nếu backend chưa gọi usp_PhienLamViec_Dat hoặc tài khoản bị khóa).
-- Các thủ tục nghiệp vụ lấy người thao tác từ đây, KHÔNG nhận MaNV do giao diện truyền lên.
CREATE OR ALTER FUNCTION dbo.fn_MaNVHienTai()
RETURNS INT
AS
BEGIN
    RETURN (SELECT MaNV FROM dbo.fn_NguoiDungHienTai());
END;
GO
