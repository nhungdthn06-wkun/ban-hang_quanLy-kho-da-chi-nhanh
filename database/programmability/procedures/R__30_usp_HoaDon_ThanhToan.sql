-- procedures/R__30_usp_HoaDon_ThanhToan.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC15: người lập thanh toán. Trừ tồn từng dòng (BR01) và chuyển HOAN_TAT trong MỘT giao dịch:
-- thiếu hàng ở bất kỳ dòng nào thì toàn bộ hóa đơn không được chốt, tồn kho không đổi.
CREATE OR ALTER PROCEDURE dbo.usp_HoaDon_ThanhToan
    @MaHoaDon          INT,
    @HinhThucThanhToan NVARCHAR(30) = N'TIEN_MAT'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @MaKho NVARCHAR(10), @NguoiLap INT, @TrangThai NVARCHAR(20),
            @SoHD NVARCHAR(30), @MaSP NVARCHAR(30), @SL DECIMAL(18,3);
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF NULLIF(LTRIM(RTRIM(@HinhThucThanhToan)), N'') IS NULL
        THROW 50026, N'Phải chọn hình thức thanh toán.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @MaKho = MaKho, @NguoiLap = NguoiLap, @TrangThai = TrangThai, @SoHD = SoHoaDon
        FROM dbo.HoaDon WITH (UPDLOCK, ROWLOCK) WHERE MaHoaDon = @MaHoaDon;

        IF @TrangThai IS NULL         THROW 50002, N'Không tìm thấy hóa đơn.', 1;
        IF @NguoiLap <> @Nguoi        THROW 50006, N'Chỉ người lập được thanh toán hóa đơn này.', 1;
        IF @TrangThai <> N'NHAP'      THROW 50003, N'BR07: Hóa đơn đã thanh toán hoặc đã hủy.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @MaHoaDon)
                                      THROW 50010, N'Hóa đơn chưa có sản phẩm.', 1;

        DECLARE c CURSOR LOCAL FAST_FORWARD FOR
            SELECT MaSP, SoLuong FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @MaHoaDon ORDER BY MaSP;
        OPEN c;
        FETCH NEXT FROM c INTO @MaSP, @SL;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @SL = -@SL;
            EXEC dbo.usp_BienDongTon @MaSP, @MaKho, @SL, N'BAN_HANG', @SoHD, @Nguoi;
            FETCH NEXT FROM c INTO @MaSP, @SL;
        END;
        CLOSE c; DEALLOCATE c;

        -- BR05: kiểm tra lại tổng tiền trước khi chốt
        IF EXISTS (SELECT 1 FROM dbo.HoaDon h
                   WHERE h.MaHoaDon = @MaHoaDon
                     AND h.TongTien <> (SELECT SUM(ThanhTien) FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @MaHoaDon))
            THROW 50015, N'BR05: Tổng tiền hóa đơn không khớp chi tiết.', 1;

        UPDATE dbo.HoaDon
        SET TrangThai = N'HOAN_TAT', NgayThanhToan = SYSDATETIME(), HinhThucThanhToan = @HinhThucThanhToan
        WHERE MaHoaDon = @MaHoaDon;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
