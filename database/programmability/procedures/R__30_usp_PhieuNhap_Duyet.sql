-- procedures/R__30_usp_PhieuNhap_Duyet.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC10: Quản lý kho duyệt (@DongY = 1) hoặc từ chối (@DongY = 0).
-- BR13 người duyệt khác người lập, BR09 đúng kho, BR07 tồn kho chỉ tăng khi duyệt.
CREATE OR ALTER PROCEDURE dbo.usp_PhieuNhap_Duyet
    @MaPhieuNhap INT,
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
        FROM dbo.PhieuNhap WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuNhap = @MaPhieuNhap;

        IF @TrangThai IS NULL           THROW 50002, N'Không tìm thấy phiếu nhập.', 1;
        IF @TrangThai <> N'CHO_DUYET'   THROW 50003, N'BR07: Phiếu không ở trạng thái chờ duyệt.', 1;
        IF @NguoiDuyet = @NguoiLap      THROW 50004, N'BR13: Người duyệt phải khác người lập.', 1;
        IF dbo.fn_LaQuanLyKho(@NguoiDuyet, @MaKho) = 0
                                        THROW 50005, N'BR09: Chỉ Quản lý kho của kho này được duyệt.', 1;

        IF @DongY = 1
        BEGIN
            -- Duyệt theo thứ tự MaSP để mọi giao dịch khóa dòng TonKho cùng một thứ tự (giảm deadlock)
            DECLARE c CURSOR LOCAL FAST_FORWARD FOR
                SELECT MaSP, SoLuong FROM dbo.ChiTietPhieuNhap WHERE MaPhieuNhap = @MaPhieuNhap ORDER BY MaSP;
            OPEN c;
            FETCH NEXT FROM c INTO @MaSP, @SL;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                EXEC dbo.usp_BienDongTon @MaSP, @MaKho, @SL, N'NHAP', @SoCT, @NguoiDuyet;
                FETCH NEXT FROM c INTO @MaSP, @SL;
            END;
            CLOSE c; DEALLOCATE c;
        END;

        UPDATE dbo.PhieuNhap
        SET TrangThai = CASE WHEN @DongY = 1 THEN N'HOAN_TAT' ELSE N'TU_CHOI' END,
            NguoiDuyet = @NguoiDuyet, NgayDuyet = SYSDATETIME()
        WHERE MaPhieuNhap = @MaPhieuNhap;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
