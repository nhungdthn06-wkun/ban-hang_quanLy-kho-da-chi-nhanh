-- procedures/R__30_usp_YeuCau_Duyet.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC16: Quản lý chi nhánh của kho đã bán duyệt / từ chối. BR13 người duyệt khác người yêu cầu.
-- BR08: hàng trả được nhập lại đúng kho đã xuất bán.
CREATE OR ALTER PROCEDURE dbo.usp_YeuCau_Duyet
    @MaYeuCau   INT,
    @NguoiDuyet INT,
    @DongY      BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @MaHoaDon INT, @Loai NVARCHAR(10), @NguoiYC INT, @TrangThai NVARCHAR(20),
            @MaKho NVARCHAR(10), @SoHD NVARCHAR(30), @NgayTT DATETIME2(0), @MaSP NVARCHAR(30), @SL DECIMAL(18,3),
            @SoNgay INT = ISNULL((SELECT TRY_CAST(GiaTri AS INT) FROM dbo.ThamSoHeThong WHERE TenThamSo = N'SO_NGAY_DOI_TRA'), 7);
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @MaHoaDon = y.MaHoaDon, @Loai = y.LoaiYeuCau, @NguoiYC = y.NguoiYeuCau, @TrangThai = y.TrangThai,
               @MaKho = h.MaKho, @SoHD = h.SoHoaDon, @NgayTT = h.NgayThanhToan
        FROM dbo.YeuCauHuyDoiTra y WITH (UPDLOCK, ROWLOCK)
        JOIN dbo.HoaDon h WITH (UPDLOCK, ROWLOCK) ON h.MaHoaDon = y.MaHoaDon
        WHERE y.MaYeuCau = @MaYeuCau;

        IF @TrangThai IS NULL          THROW 50002, N'Không tìm thấy yêu cầu.', 1;
        IF @TrangThai <> N'CHO_DUYET'  THROW 50003, N'BR07: Yêu cầu không ở trạng thái chờ duyệt.', 1;
        IF @NguoiDuyet = @NguoiYC      THROW 50004, N'BR13: Người duyệt phải khác người yêu cầu.', 1;
        IF dbo.fn_LaQuanLyChiNhanhCuaKho(@NguoiDuyet, @MaKho) = 0
            THROW 50005, N'UC16: Chỉ Quản lý chi nhánh của kho xuất bán được duyệt.', 1;

        IF @DongY = 1
        BEGIN
            IF DATEDIFF(DAY, @NgayTT, SYSDATETIME()) > @SoNgay
                THROW 50016, N'BR08: Đã quá số ngày cho phép hủy/đổi trả.', 1;

            DECLARE c CURSOR LOCAL FAST_FORWARD FOR
                SELECT MaSP, SoLuongTra FROM dbo.ChiTietDoiTra WHERE MaYeuCau = @MaYeuCau ORDER BY MaSP;
            OPEN c;
            FETCH NEXT FROM c INTO @MaSP, @SL;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                EXEC dbo.usp_BienDongTon @MaSP, @MaKho, @SL, N'HOAN_DOI_TRA', @SoHD, @NguoiDuyet;
                FETCH NEXT FROM c INTO @MaSP, @SL;
            END;
            CLOSE c; DEALLOCATE c;
        END;

        UPDATE dbo.YeuCauHuyDoiTra
        SET TrangThai = CASE WHEN @DongY = 1 THEN N'DA_DUYET' ELSE N'TU_CHOI' END,
            NguoiDuyet = @NguoiDuyet, NgayDuyet = SYSDATETIME()
        WHERE MaYeuCau = @MaYeuCau;

        EXEC sys.sp_set_session_context @key = N'MaNV', @value = @NguoiDuyet;  -- nhật ký hóa đơn ghi đúng người duyệt
        UPDATE dbo.HoaDon
        SET TrangThai = CASE
                WHEN @DongY = 1 AND @Loai = N'HUY' THEN N'DA_HUY'
                WHEN @DongY = 1 THEN N'DA_DOI_TRA'
                WHEN EXISTS (SELECT 1 FROM dbo.YeuCauHuyDoiTra
                             WHERE MaHoaDon = @MaHoaDon AND TrangThai = N'DA_DUYET') THEN N'DA_DOI_TRA'
                ELSE N'HOAN_TAT' END
        WHERE MaHoaDon = @MaHoaDon;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
