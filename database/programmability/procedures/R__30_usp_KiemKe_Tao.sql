-- procedures/R__30_usp_KiemKe_Tao.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC12: tạo phiếu kiểm kê và chụp tồn sổ hiện tại của mọi sản phẩm trong kho.
CREATE OR ALTER PROCEDURE dbo.usp_KiemKe_Tao
    @MaKho NVARCHAR(10), @NguoiLap INT,
    @MaPhieuKK INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.PhanCongKho WHERE MaNV = @NguoiLap AND MaKho = @MaKho)
        THROW 50009, N'BR09: Nhân viên không được phân công tại kho này.', 1;
    DECLARE @TienTo NVARCHAR(10) = ISNULL((SELECT GiaTri FROM dbo.ThamSoHeThong WHERE TenThamSo = N'TIEN_TO_PHIEU_KK'), N'KK');
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO dbo.PhieuKiemKe (SoChungTu, MaKho, NguoiLap)
        VALUES (CONCAT(@TienTo, NEXT VALUE FOR dbo.seq_SoChungTu), @MaKho, @NguoiLap);
        SET @MaPhieuKK = SCOPE_IDENTITY();

        INSERT INTO dbo.ChiTietKiemKe (MaPhieuKK, MaSP, SoLuongSo)
        SELECT @MaPhieuKK, MaSP, SoLuongTon FROM dbo.TonKho WHERE MaKho = @MaKho;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
