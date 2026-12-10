-- procedures/R__30_usp_DieuChuyen_NhanHang.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR06 bước 2: kho đích xác nhận nhận hàng, cộng tồn theo SoLuongNhan, phiếu chuyển HOAN_TAT.
-- Trước khi gọi, ứng dụng UPDATE ChiTietDieuChuyen.SoLuongNhan (+ LyDoChenhLech nếu nhận thiếu).
-- Dòng nào SoLuongNhan còn NULL được hiểu là nhận đủ.
CREATE OR ALTER PROCEDURE dbo.usp_DieuChuyen_NhanHang
    @MaPhieuDC    INT,
    @NguoiXacNhan INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @KhoNhan NVARCHAR(10), @TrangThai NVARCHAR(20), @SoCT NVARCHAR(30), @MaSP NVARCHAR(30), @SL DECIMAL(18,3);
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @KhoNhan = MaKhoNhan, @TrangThai = TrangThai, @SoCT = SoChungTu
        FROM dbo.PhieuDieuChuyen WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuDC = @MaPhieuDC;

        IF @TrangThai IS NULL OR @TrangThai <> N'DANG_VAN_CHUYEN'
            THROW 50003, N'BR07: Phiếu phải đang vận chuyển mới được xác nhận nhận.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.PhanCongKho WHERE MaNV = @NguoiXacNhan AND MaKho = @KhoNhan)
            THROW 50009, N'BR09: Người xác nhận không thuộc kho đích.', 1;

        UPDATE dbo.ChiTietDieuChuyen SET SoLuongNhan = SoLuongXuat
        WHERE MaPhieuDC = @MaPhieuDC AND SoLuongNhan IS NULL;

        IF EXISTS (SELECT 1 FROM dbo.ChiTietDieuChuyen
                   WHERE MaPhieuDC = @MaPhieuDC AND SoLuongNhan < SoLuongXuat
                     AND NULLIF(LTRIM(RTRIM(LyDoChenhLech)), N'') IS NULL)
            THROW 50012, N'BR06: Dòng nhận thiếu phải ghi lý do chênh lệch.', 1;

        DECLARE c CURSOR LOCAL FAST_FORWARD FOR
            SELECT MaSP, SoLuongNhan FROM dbo.ChiTietDieuChuyen
            WHERE MaPhieuDC = @MaPhieuDC AND SoLuongNhan > 0 ORDER BY MaSP;
        OPEN c;
        FETCH NEXT FROM c INTO @MaSP, @SL;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            EXEC dbo.usp_BienDongTon @MaSP, @KhoNhan, @SL, N'DIEU_CHUYEN_VAO', @SoCT, @NguoiXacNhan;
            FETCH NEXT FROM c INTO @MaSP, @SL;
        END;
        CLOSE c; DEALLOCATE c;

        UPDATE dbo.PhieuDieuChuyen
        SET TrangThai = N'HOAN_TAT', NgayNhan = SYSDATETIME(), NguoiXacNhan = @NguoiXacNhan
        WHERE MaPhieuDC = @MaPhieuDC;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
