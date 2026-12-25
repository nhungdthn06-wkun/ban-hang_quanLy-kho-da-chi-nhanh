-- procedures/R__30_usp_KiemKe_Tao.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC13: NV kho / QL kho được phân công lập phiếu kiểm kê; hệ thống chụp số tồn sổ hiện tại vào SoLuongSo.
-- Số đếm thực tế ghi bằng usp_ChungTu_LuuChiTiet 'KK'.
CREATE OR ALTER PROCEDURE dbo.usp_KiemKe_Tao
    @MaKho NVARCHAR(10),
    @MaPhieuKK INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai();
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Kho WHERE MaKho = @MaKho AND TrangThai = 1)
        THROW 50002, N'Kho không tồn tại hoặc đã ngừng hoạt động.', 1;
    IF dbo.fn_LaNhanVienKho(@Nguoi, @MaKho) = 0
        THROW 50009, N'BR09: Chỉ NV kho / QL kho được phân công tại kho này mới được lập phiếu kiểm kê.', 1;
    DECLARE @TienTo NVARCHAR(10) = ISNULL((SELECT GiaTri FROM dbo.ThamSoHeThong WHERE TenThamSo = N'TIEN_TO_PHIEU_KK'), N'KK');
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO dbo.PhieuKiemKe (SoChungTu, MaKho, NguoiLap)
        VALUES (CONCAT(@TienTo, NEXT VALUE FOR dbo.seq_SoChungTu), @MaKho, @Nguoi);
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
