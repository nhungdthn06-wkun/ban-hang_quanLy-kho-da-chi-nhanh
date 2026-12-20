-- procedures/R__30_usp_YeuCau_Duyet.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC16: theo thống nhất của nhóm, Quản lý chi nhánh (của chi nhánh có kho đã bán) duyệt / từ chối.
-- BR13 người duyệt khác người yêu cầu. Yêu cầu đã duyệt / từ chối thì không duyệt lại được (khóa UPDLOCK
-- + kiểm tra CHO_DUYET). Kiểm tra lại BR08 (không vượt số đã mua) ngay lúc duyệt.
-- BR08: hàng trả được nhập lại đúng kho đã xuất bán (HOAN_DOI_TRA).
CREATE OR ALTER PROCEDURE dbo.usp_YeuCau_Duyet
    @MaYeuCau INT,
    @DongY    BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @MaHoaDon INT, @Loai NVARCHAR(10), @NguoiYC INT,
            @TrangThai NVARCHAR(20), @NgayYC DATETIME2(0), @MaKho NVARCHAR(10), @SoHD NVARCHAR(30),
            @NgayTT DATETIME2(0), @MaSP NVARCHAR(30), @SL DECIMAL(18,3),
            @SoNgay INT = ISNULL((SELECT TRY_CAST(GiaTri AS INT) FROM dbo.ThamSoHeThong WHERE TenThamSo = N'SO_NGAY_DOI_TRA'), 7);
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @MaHoaDon = y.MaHoaDon, @Loai = y.LoaiYeuCau, @NguoiYC = y.NguoiYeuCau, @TrangThai = y.TrangThai,
               @NgayYC = y.NgayYeuCau, @MaKho = h.MaKho, @SoHD = h.SoHoaDon, @NgayTT = h.NgayThanhToan
        FROM dbo.YeuCauHuyDoiTra y WITH (UPDLOCK, ROWLOCK)
        JOIN dbo.HoaDon h WITH (UPDLOCK, ROWLOCK) ON h.MaHoaDon = y.MaHoaDon
        WHERE y.MaYeuCau = @MaYeuCau;

        IF @TrangThai IS NULL          THROW 50002, N'Không tìm thấy yêu cầu.', 1;
        IF @TrangThai <> N'CHO_DUYET'  THROW 50003, N'BR07: Yêu cầu đã được xử lý, không duyệt lại được.', 1;
        IF @Nguoi = @NguoiYC           THROW 50004, N'BR13: Người duyệt phải khác người yêu cầu.', 1;
        IF dbo.fn_LaQuanLyChiNhanhCuaKho(@Nguoi, @MaKho) = 0
            THROW 50005, N'UC16: Chỉ Quản lý chi nhánh của kho đã bán được duyệt yêu cầu hủy / đổi trả.', 1;

        IF @DongY = 1
        BEGIN
            IF DATEDIFF(DAY, @NgayTT, @NgayYC) > @SoNgay
                THROW 50016, N'BR08: Yêu cầu được tạo khi đã quá số ngày cho phép hủy/đổi trả.', 1;
            IF EXISTS (SELECT 1
                       FROM dbo.ChiTietHoaDon cthd
                       JOIN (SELECT ct.MaSP, SUM(ct.SoLuongTra) AS SL
                             FROM dbo.ChiTietDoiTra ct JOIN dbo.YeuCauHuyDoiTra y ON y.MaYeuCau = ct.MaYeuCau
                             WHERE y.MaHoaDon = @MaHoaDon AND (y.TrangThai = N'DA_DUYET' OR y.MaYeuCau = @MaYeuCau)
                             GROUP BY ct.MaSP) t ON t.MaSP = cthd.MaSP
                       WHERE cthd.MaHoaDon = @MaHoaDon AND t.SL > cthd.SoLuong)
                THROW 50018, N'BR08: Số lượng trả vượt quá số lượng đã mua.', 1;

            DECLARE c CURSOR LOCAL FAST_FORWARD FOR
                SELECT MaSP, SoLuongTra FROM dbo.ChiTietDoiTra WHERE MaYeuCau = @MaYeuCau ORDER BY MaSP;
            OPEN c;
            FETCH NEXT FROM c INTO @MaSP, @SL;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                EXEC dbo.usp_BienDongTon @MaSP, @MaKho, @SL, N'HOAN_DOI_TRA', @SoHD, @Nguoi;
                FETCH NEXT FROM c INTO @MaSP, @SL;
            END;
            CLOSE c; DEALLOCATE c;
        END;

        UPDATE dbo.YeuCauHuyDoiTra
        SET TrangThai = CASE WHEN @DongY = 1 THEN N'DA_DUYET' ELSE N'TU_CHOI' END,
            NguoiDuyet = @Nguoi, NgayDuyet = SYSDATETIME()
        WHERE MaYeuCau = @MaYeuCau;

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
