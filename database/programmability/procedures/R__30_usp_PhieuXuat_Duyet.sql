-- procedures/R__30_usp_PhieuXuat_Duyet.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC10: CHỈ Quản lý kho của kho xuất duyệt. Duyệt thì trừ tồn (BR01 chống âm kho), loại XUAT_KHAC.
CREATE OR ALTER PROCEDURE dbo.usp_PhieuXuat_Duyet
    @MaPhieuXuat INT,
    @DongY       BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @MaKho NVARCHAR(10), @NguoiLap INT, @TrangThai NVARCHAR(20),
            @SoCT NVARCHAR(30), @MaSP NVARCHAR(30), @SL DECIMAL(18,3);
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @MaKho = MaKho, @NguoiLap = NguoiLap, @TrangThai = TrangThai, @SoCT = SoChungTu
        FROM dbo.PhieuXuat WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuXuat = @MaPhieuXuat;

        IF @TrangThai IS NULL           THROW 50002, N'Không tìm thấy phiếu xuất.', 1;
        IF @TrangThai <> N'CHO_DUYET'   THROW 50003, N'BR07: Phiếu không ở trạng thái chờ duyệt.', 1;
        IF @Nguoi = @NguoiLap           THROW 50004, N'BR13: Người duyệt phải khác người lập.', 1;
        IF dbo.fn_LaQuanLyKho(@Nguoi, @MaKho) = 0
                                        THROW 50005, N'BR09: Chỉ Quản lý kho của kho này được duyệt.', 1;

        IF @DongY = 1
        BEGIN
            DECLARE c CURSOR LOCAL FAST_FORWARD FOR
                SELECT MaSP, SoLuong FROM dbo.ChiTietPhieuXuat WHERE MaPhieuXuat = @MaPhieuXuat ORDER BY MaSP;
            OPEN c;
            FETCH NEXT FROM c INTO @MaSP, @SL;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                SET @SL = -@SL;
                EXEC dbo.usp_BienDongTon @MaSP, @MaKho, @SL, N'XUAT_KHAC', @SoCT, @Nguoi;
                FETCH NEXT FROM c INTO @MaSP, @SL;
            END;
            CLOSE c; DEALLOCATE c;
        END;

        UPDATE dbo.PhieuXuat
        SET TrangThai = CASE WHEN @DongY = 1 THEN N'HOAN_TAT' ELSE N'TU_CHOI' END,
            NguoiDuyet = @Nguoi, NgayDuyet = SYSDATETIME()
        WHERE MaPhieuXuat = @MaPhieuXuat;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
