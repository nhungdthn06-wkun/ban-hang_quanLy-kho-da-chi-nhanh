-- procedures/R__30_usp_DieuChuyen_XuatHang.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR06 bước 1: kho nguồn xuất hàng, trừ tồn kho nguồn, phiếu chuyển sang DANG_VAN_CHUYEN.
CREATE OR ALTER PROCEDURE dbo.usp_DieuChuyen_XuatHang
    @MaPhieuDC     INT,
    @NguoiThucHien INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @KhoXuat NVARCHAR(10), @TrangThai NVARCHAR(20), @SoCT NVARCHAR(30), @MaSP NVARCHAR(30), @SL DECIMAL(18,3);
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @KhoXuat = MaKhoXuat, @TrangThai = TrangThai, @SoCT = SoChungTu
        FROM dbo.PhieuDieuChuyen WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuDC = @MaPhieuDC;

        IF @TrangThai IS NULL OR @TrangThai <> N'DA_DUYET'
            THROW 50003, N'BR07: Phiếu phải ở trạng thái đã duyệt mới được xuất hàng.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.PhanCongKho WHERE MaNV = @NguoiThucHien AND MaKho = @KhoXuat)
            THROW 50009, N'BR09: Người xuất hàng không thuộc kho nguồn.', 1;

        DECLARE c CURSOR LOCAL FAST_FORWARD FOR
            SELECT MaSP, SoLuongXuat FROM dbo.ChiTietDieuChuyen WHERE MaPhieuDC = @MaPhieuDC ORDER BY MaSP;
        OPEN c;
        FETCH NEXT FROM c INTO @MaSP, @SL;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @SL = -@SL;
            EXEC dbo.usp_BienDongTon @MaSP, @KhoXuat, @SL, N'DIEU_CHUYEN_RA', @SoCT, @NguoiThucHien;
            FETCH NEXT FROM c INTO @MaSP, @SL;
        END;
        CLOSE c; DEALLOCATE c;

        UPDATE dbo.PhieuDieuChuyen SET TrangThai = N'DANG_VAN_CHUYEN', NgayXuat = SYSDATETIME()
        WHERE MaPhieuDC = @MaPhieuDC;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
