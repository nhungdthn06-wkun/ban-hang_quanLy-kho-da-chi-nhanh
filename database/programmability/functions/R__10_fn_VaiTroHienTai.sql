-- functions/R__10_fn_VaiTroHienTai.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Vai trò (VaiTro.MaVaiTro) của người đang thao tác: QUAN_TRI, QL_CHI_NHANH, QL_KHO, NV_KHO, NV_BAN_HANG.
CREATE OR ALTER FUNCTION dbo.fn_VaiTroHienTai()
RETURNS NVARCHAR(30)
AS
BEGIN
    RETURN (SELECT MaVaiTro FROM dbo.fn_NguoiDungHienTai());
END;
GO
