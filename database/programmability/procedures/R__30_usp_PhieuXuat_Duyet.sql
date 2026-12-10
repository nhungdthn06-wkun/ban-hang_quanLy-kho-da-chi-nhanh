-- procedures/R__30_usp_PhieuXuat_Duyet.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC10: duyệt phiếu xuất thì trừ tồn (BR01 chống âm kho).
CREATE OR ALTER PROCEDURE dbo.usp_PhieuXuat_Duyet
    @MaPhieuXuat INT,
    @NguoiDuyet  INT,
    @DongY       BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @MaKho NVARCHAR(10), @NguoiLap INT, @TrangThai NVARCHAR(20), @SoCT NVARCHAR(30),
            @MaSP NVARCHAR(30), @SL DECIMAL(18,3);
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @MaKho = MaKho, @NguoiLap = NguoiLap, @TrangThai = TrangThai, @SoCT = SoChungTu
        FROM dbo.PhieuXuat WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuXuat = @MaPhieuXuat;

        IF @TrangThai IS NULL           THROW 50002, N'Không tìm thấy phiếu xuất.', 1;
        IF @TrangThai <> N'CHO_DUYET'   THROW 50003, N'BR07: Phiếu không ở trạng thái chờ duyệt.', 1;
        IF @NguoiDuyet = @NguoiLap      THROW 50004, N'BR13: Người duyệt phải khác người lập.', 1;
        IF dbo.fn_LaQuanLyKho(@NguoiDuyet, @MaKho) = 0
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
                EXEC dbo.usp_BienDongTon @MaSP, @MaKho, @SL, N'XUAT_KHAC', @SoCT, @NguoiDuyet;
                FETCH NEXT FROM c INTO @MaSP, @SL;
            END;
            CLOSE c; DEALLOCATE c;
        END;

        UPDATE dbo.PhieuXuat
        SET TrangThai = CASE WHEN @DongY = 1 THEN N'HOAN_TAT' ELSE N'TU_CHOI' END,
            NguoiDuyet = @NguoiDuyet, NgayDuyet = SYSDATETIME()
        WHERE MaPhieuXuat = @MaPhieuXuat;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
