-- procedures/R__30_usp_HoaDon_XoaSanPham.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC15: bỏ một dòng khỏi hóa đơn nháp (trigger chặn nếu hóa đơn đã thanh toán).
CREATE OR ALTER PROCEDURE dbo.usp_HoaDon_XoaSanPham
    @MaHoaDon INT, @MaSP NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @MaHoaDon AND MaSP = @MaSP;
END;
GO
