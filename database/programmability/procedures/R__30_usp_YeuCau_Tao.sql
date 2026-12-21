-- procedures/R__30_usp_YeuCau_Tao.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC16, BR08: NV bán hàng được phân công tại kho đã bán tạo yêu cầu hủy hoặc đổi trả hóa đơn đã thanh toán.
--   HUY     : trả lại toàn bộ số lượng CÒN LẠI của hóa đơn (không cần @ChiTietJson).
--   DOI_TRA : @ChiTietJson = N'[{"MaSP":"SP001","SoLuong":1}]'
-- Kiểm tra: có lý do; trong hạn SO_NGAY_DOI_TRA; sản phẩm phải thuộc hóa đơn gốc (50019);
-- tổng trả (các yêu cầu ĐÃ DUYỆT trước đó + yêu cầu này) không vượt số đã mua (50018).
-- Mỗi hóa đơn chỉ có một yêu cầu chờ duyệt (hóa đơn chuyển CHO_DUYET_DOI_TRA).
CREATE OR ALTER PROCEDURE dbo.usp_YeuCau_Tao
    @MaHoaDon     INT,
    @LoaiYeuCau   NVARCHAR(10),
    @LyDo         NVARCHAR(255),
    @ChiTietJson  NVARCHAR(MAX) = NULL,
    @MaYeuCau     INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @TrangThai NVARCHAR(30), @NgayTT DATETIME2(0), @MaKho NVARCHAR(10),
            @SoNgay INT = ISNULL((SELECT TRY_CAST(GiaTri AS INT) FROM dbo.ThamSoHeThong WHERE TenThamSo = N'SO_NGAY_DOI_TRA'), 7);
    DECLARE @Tra TABLE (MaSP NVARCHAR(30) PRIMARY KEY, SoLuong DECIMAL(18,3));
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF @LoaiYeuCau IS NULL OR @LoaiYeuCau NOT IN (N'HUY', N'DOI_TRA') THROW 50027, N'Loại yêu cầu phải là HUY hoặc DOI_TRA.', 1;
    IF NULLIF(LTRIM(RTRIM(@LyDo)), N'') IS NULL THROW 50028, N'Phải ghi lý do hủy/đổi trả.', 1;
    IF @LoaiYeuCau = N'DOI_TRA' AND (ISJSON(@ChiTietJson) <> 1 OR LEFT(LTRIM(@ChiTietJson), 1) <> N'[')
        THROW 50029, N'Đổi trả phải truyền danh sách sản phẩm dạng mảng JSON hợp lệ.', 1;
    IF @LoaiYeuCau = N'DOI_TRA'
    BEGIN
        IF EXISTS (SELECT 1 FROM OPENJSON(@ChiTietJson) WITH (MaSP NVARCHAR(30), SoLuong DECIMAL(18,3))
                   WHERE MaSP IS NULL OR SoLuong IS NULL OR SoLuong <= 0)
            THROW 50025, N'Mỗi dòng đổi trả phải có MaSP và số lượng lớn hơn 0.', 1;
        INSERT INTO @Tra (MaSP, SoLuong)
        SELECT MaSP, SUM(SoLuong) FROM OPENJSON(@ChiTietJson) WITH (MaSP NVARCHAR(30), SoLuong DECIMAL(18,3))
        GROUP BY MaSP;
    END;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @TrangThai = TrangThai, @NgayTT = NgayThanhToan, @MaKho = MaKho
        FROM dbo.HoaDon WITH (UPDLOCK, ROWLOCK) WHERE MaHoaDon = @MaHoaDon;

        IF @TrangThai IS NULL THROW 50002, N'Không tìm thấy hóa đơn.', 1;
        IF dbo.fn_LaNhanVienBanHang(@Nguoi, @MaKho) = 0
            THROW 50009, N'BR09: Chỉ NV bán hàng được phân công tại kho đã bán mới được tạo yêu cầu.', 1;
        IF @TrangThai NOT IN (N'HOAN_TAT', N'DA_DOI_TRA')
            THROW 50003, N'BR07: Hóa đơn không ở trạng thái được hủy/đổi trả (đang chờ duyệt hoặc đã hủy).', 1;
        IF DATEDIFF(DAY, @NgayTT, SYSDATETIME()) > @SoNgay
            THROW 50016, N'BR08: Đã quá số ngày cho phép hủy/đổi trả.', 1;

        -- Số lượng đã trả ở các yêu cầu được duyệt trước đó
        DECLARE @DaTra TABLE (MaSP NVARCHAR(30) PRIMARY KEY, SL DECIMAL(18,3));
        INSERT INTO @DaTra (MaSP, SL)
        SELECT ct.MaSP, SUM(ct.SoLuongTra)
        FROM dbo.ChiTietDoiTra ct JOIN dbo.YeuCauHuyDoiTra y ON y.MaYeuCau = ct.MaYeuCau
        WHERE y.MaHoaDon = @MaHoaDon AND y.TrangThai = N'DA_DUYET'
        GROUP BY ct.MaSP;

        IF @LoaiYeuCau = N'HUY'
            INSERT INTO @Tra (MaSP, SoLuong)
            SELECT cthd.MaSP, cthd.SoLuong - ISNULL(dt.SL, 0)
            FROM dbo.ChiTietHoaDon cthd LEFT JOIN @DaTra dt ON dt.MaSP = cthd.MaSP
            WHERE cthd.MaHoaDon = @MaHoaDon AND cthd.SoLuong - ISNULL(dt.SL, 0) > 0;
        ELSE IF EXISTS (SELECT 1 FROM @Tra t WHERE NOT EXISTS
                        (SELECT 1 FROM dbo.ChiTietHoaDon cthd WHERE cthd.MaHoaDon = @MaHoaDon AND cthd.MaSP = t.MaSP))
            THROW 50019, N'BR08: Có sản phẩm không thuộc hóa đơn gốc.', 1;

        IF NOT EXISTS (SELECT 1 FROM @Tra)
            THROW 50017, N'Yêu cầu không có sản phẩm nào để trả (hóa đơn đã được trả hết).', 1;
        IF EXISTS (SELECT 1 FROM @Tra t
                   JOIN dbo.ChiTietHoaDon cthd ON cthd.MaHoaDon = @MaHoaDon AND cthd.MaSP = t.MaSP
                   LEFT JOIN @DaTra dt ON dt.MaSP = t.MaSP
                   WHERE t.SoLuong + ISNULL(dt.SL, 0) > cthd.SoLuong)
            THROW 50018, N'BR08: Số lượng trả (kể cả các lần trả đã duyệt) vượt quá số lượng đã mua.', 1;

        INSERT INTO dbo.YeuCauHuyDoiTra (MaHoaDon, LoaiYeuCau, NguoiYeuCau, LyDo)
        VALUES (@MaHoaDon, @LoaiYeuCau, @Nguoi, @LyDo);
        SET @MaYeuCau = SCOPE_IDENTITY();

        INSERT INTO dbo.ChiTietDoiTra (MaYeuCau, MaHoaDon, MaSP, SoLuongTra)
        SELECT @MaYeuCau, @MaHoaDon, MaSP, SoLuong FROM @Tra;

        UPDATE dbo.HoaDon SET TrangThai = N'CHO_DUYET_DOI_TRA' WHERE MaHoaDon = @MaHoaDon;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
