-- procedures/R__30_usp_HoaDon_XoaNhap.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC15: bỏ hẳn một hóa đơn chưa thanh toán (NHAP). Hóa đơn chưa thanh toán chưa ảnh hưởng tồn kho
-- hay doanh thu nên được xóa; hóa đơn đã thanh toán thì phải đi qua yêu cầu hủy (UC16).
CREATE OR ALTER PROCEDURE dbo.usp_HoaDon_XoaNhap
    @MaHoaDon INT, @NguoiThucHien INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.HoaDon WITH (UPDLOCK) WHERE MaHoaDon = @MaHoaDon AND TrangThai = N'NHAP'
                       AND NguoiLap = @NguoiThucHien)
            THROW 50003, N'BR07: Chỉ người lập được bỏ hóa đơn và hóa đơn phải chưa thanh toán.', 1;
        DELETE FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @MaHoaDon;
        DELETE FROM dbo.HoaDon WHERE MaHoaDon = @MaHoaDon;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
