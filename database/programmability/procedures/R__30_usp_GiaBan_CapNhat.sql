-- procedures/R__30_usp_GiaBan_CapNhat.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC05, BR02: chỉ Quản trị viên được thiết lập / cập nhật giá bán. Lịch sử giá nằm ở GiaBanLichSu (temporal),
-- trigger trg_GiaBan_KiemSoat ghi nhật ký giá cũ / giá mới.
CREATE OR ALTER PROCEDURE dbo.usp_GiaBan_CapNhat
    @MaSP   NVARCHAR(30),
    @GiaMoi DECIMAL(18,2)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai();
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF ISNULL(dbo.fn_VaiTroHienTai(), N'') <> N'QUAN_TRI'
        THROW 50120, N'BR02: Chỉ Quản trị viên được thiết lập hoặc cập nhật giá bán.', 1;
    IF @GiaMoi IS NULL OR @GiaMoi <= 0
        THROW 50021, N'Giá bán phải lớn hơn 0.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.SanPham WHERE MaSP = @MaSP)
        THROW 50032, N'Sản phẩm không tồn tại.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.GiaBan SET GiaBan = @GiaMoi, NguoiCapNhat = @Nguoi WHERE MaSP = @MaSP;
        IF @@ROWCOUNT = 0
            INSERT INTO dbo.GiaBan (MaSP, GiaBan, NguoiCapNhat) VALUES (@MaSP, @GiaMoi, @Nguoi);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
