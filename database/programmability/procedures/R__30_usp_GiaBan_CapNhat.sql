-- procedures/R__30_usp_GiaBan_CapNhat.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC05, BR02: thiết lập hoặc đổi giá bán. Lịch sử giá tự lưu vào GiaBanLichSu (Temporal Table),
-- trigger trg_GiaBan_KiemSoat ghi nhật ký giá cũ / giá mới.
CREATE OR ALTER PROCEDURE dbo.usp_GiaBan_CapNhat
    @MaSP         NVARCHAR(30),
    @GiaMoi       DECIMAL(18,2),
    @NguoiCapNhat INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.NhanVien WHERE MaNV = @NguoiCapNhat AND MaVaiTro = N'QUAN_TRI' AND TrangThai = 1)
        THROW 50120, N'BR02: Chỉ Quản trị viên được thiết lập hoặc cập nhật giá bán.', 1;
    IF @GiaMoi IS NULL OR @GiaMoi <= 0
        THROW 50021, N'Giá bán phải lớn hơn 0.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.GiaBan SET GiaBan = @GiaMoi, NguoiCapNhat = @NguoiCapNhat WHERE MaSP = @MaSP;
        IF @@ROWCOUNT = 0
            INSERT INTO dbo.GiaBan (MaSP, GiaBan, NguoiCapNhat) VALUES (@MaSP, @GiaMoi, @NguoiCapNhat);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
