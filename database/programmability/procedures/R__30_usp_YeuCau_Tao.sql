-- procedures/R__30_usp_YeuCau_Tao.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC16, BR08: tạo yêu cầu hủy hoặc đổi trả hóa đơn đã thanh toán.
--   HUY     : trả lại toàn bộ số lượng còn lại của hóa đơn (không cần @ChiTietJson).
--   DOI_TRA : @ChiTietJson = N'[{"MaSP":"SP001","SoLuong":1}]'
-- Kiểm tra hạn SO_NGAY_DOI_TRA và tổng số lượng trả không vượt số đã bán.
CREATE OR ALTER PROCEDURE dbo.usp_YeuCau_Tao
    @MaHoaDon     INT,
    @LoaiYeuCau   NVARCHAR(10),
    @NguoiYeuCau  INT,
    @LyDo         NVARCHAR(255),
    @ChiTietJson  NVARCHAR(MAX) = NULL,
    @MaYeuCau     INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @TrangThai NVARCHAR(30), @NgayTT DATETIME2(0), @MaKho NVARCHAR(10),
            @SoNgay INT = ISNULL((SELECT TRY_CAST(GiaTri AS INT) FROM dbo.ThamSoHeThong WHERE TenThamSo = N'SO_NGAY_DOI_TRA'), 7);
    IF @LoaiYeuCau NOT IN (N'HUY', N'DOI_TRA') THROW 50027, N'Loại yêu cầu phải là HUY hoặc DOI_TRA.', 1;
    IF NULLIF(LTRIM(RTRIM(@LyDo)), N'') IS NULL THROW 50028, N'Phải ghi lý do hủy/đổi trả.', 1;
    IF @LoaiYeuCau = N'DOI_TRA' AND ISJSON(@ChiTietJson) <> 1
        THROW 50029, N'Đổi trả phải truyền danh sách sản phẩm dạng JSON hợp lệ.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @TrangThai = TrangThai, @NgayTT = NgayThanhToan, @MaKho = MaKho
        FROM dbo.HoaDon WITH (UPDLOCK, ROWLOCK) WHERE MaHoaDon = @MaHoaDon;

        IF @TrangThai IS NULL THROW 50002, N'Không tìm thấy hóa đơn.', 1;
        IF @TrangThai NOT IN (N'HOAN_TAT', N'DA_DOI_TRA')
            THROW 50003, N'BR07: Hóa đơn không ở trạng thái được hủy/đổi trả.', 1;
        IF DATEDIFF(DAY, @NgayTT, SYSDATETIME()) > @SoNgay
            THROW 50016, N'BR08: Đã quá số ngày cho phép hủy/đổi trả.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_KhoDuocXem(@NguoiYeuCau) WHERE MaKho = @MaKho)
            THROW 50009, N'BR09: Người yêu cầu không thuộc kho đã bán hóa đơn này.', 1;

        INSERT INTO dbo.YeuCauHuyDoiTra (MaHoaDon, LoaiYeuCau, NguoiYeuCau, LyDo)
        VALUES (@MaHoaDon, @LoaiYeuCau, @NguoiYeuCau, @LyDo);
        SET @MaYeuCau = SCOPE_IDENTITY();

        -- Số lượng đã trả ở các yêu cầu được duyệt trước đó
        ;WITH DaTra AS (
            SELECT ct.MaSP, SUM(ct.SoLuongTra) AS SL
            FROM dbo.ChiTietDoiTra ct JOIN dbo.YeuCauHuyDoiTra y ON y.MaYeuCau = ct.MaYeuCau
            WHERE y.MaHoaDon = @MaHoaDon AND y.TrangThai = N'DA_DUYET'
            GROUP BY ct.MaSP)
        INSERT INTO dbo.ChiTietDoiTra (MaYeuCau, MaHoaDon, MaSP, SoLuongTra)
        SELECT @MaYeuCau, @MaHoaDon, x.MaSP, SUM(x.SoLuong)
        FROM (
            SELECT cthd.MaSP, cthd.SoLuong - ISNULL(dt.SL, 0) AS SoLuong
            FROM dbo.ChiTietHoaDon cthd LEFT JOIN DaTra dt ON dt.MaSP = cthd.MaSP
            WHERE @LoaiYeuCau = N'HUY' AND cthd.MaHoaDon = @MaHoaDon
            UNION ALL
            SELECT j.MaSP, j.SoLuong
            FROM OPENJSON(@ChiTietJson) WITH (MaSP NVARCHAR(30), SoLuong DECIMAL(18,3)) j
            WHERE @LoaiYeuCau = N'DOI_TRA'
        ) x
        WHERE x.SoLuong > 0
        GROUP BY x.MaSP;

        IF NOT EXISTS (SELECT 1 FROM dbo.ChiTietDoiTra WHERE MaYeuCau = @MaYeuCau)
            THROW 50017, N'Yêu cầu không có sản phẩm nào để trả.', 1;

        -- BR08: tổng trả (đã duyệt + yêu cầu này) không vượt số đã bán
        IF EXISTS (
            SELECT 1
            FROM dbo.ChiTietHoaDon cthd
            JOIN (SELECT ct.MaSP, SUM(ct.SoLuongTra) AS SL
                  FROM dbo.ChiTietDoiTra ct JOIN dbo.YeuCauHuyDoiTra y ON y.MaYeuCau = ct.MaYeuCau
                  WHERE y.MaHoaDon = @MaHoaDon AND (y.TrangThai = N'DA_DUYET' OR y.MaYeuCau = @MaYeuCau)
                  GROUP BY ct.MaSP) t ON t.MaSP = cthd.MaSP
            WHERE cthd.MaHoaDon = @MaHoaDon AND t.SL > cthd.SoLuong)
            THROW 50018, N'BR08: Số lượng trả vượt quá số lượng đã bán.', 1;

        UPDATE dbo.HoaDon SET TrangThai = N'CHO_DUYET_DOI_TRA' WHERE MaHoaDon = @MaHoaDon;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
