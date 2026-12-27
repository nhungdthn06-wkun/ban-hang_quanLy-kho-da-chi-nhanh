-- procedures/R__30_usp_DieuChuyen_NhanHang.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC09, BR06 bước 2: CHỈ Quản lý kho của KHO NHẬN xác nhận nhận hàng; người đó được ghi vào NguoiXacNhan.
-- @ChiTietJson (tùy chọn) = [{"MaSP":"SP001","SoLuongNhan":8,"LyDoChenhLech":"Vỡ 2 cái khi vận chuyển"}]
--   Sản phẩm không có trong JSON được hiểu là nhận đủ. Nhận thiếu bắt buộc ghi lý do (50012).
-- Cộng tồn kho nhận (DIEU_CHUYEN_VAO) và chuyển HOAN_TAT trong một giao dịch.
CREATE OR ALTER PROCEDURE dbo.usp_DieuChuyen_NhanHang
    @MaPhieuDC   INT,
    @ChiTietJson NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @KhoNhan NVARCHAR(10), @TrangThai NVARCHAR(20), @SoCT NVARCHAR(30),
            @MaSP NVARCHAR(30), @SL DECIMAL(18,3);
    DECLARE @Nhan TABLE (
        MaSP          NVARCHAR(30) NOT NULL PRIMARY KEY,
        SoLuongNhan   DECIMAL(18,3),
        LyDoChenhLech NVARCHAR(255)
    );
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF @ChiTietJson IS NOT NULL
    BEGIN
        IF ISJSON(@ChiTietJson) <> 1 OR LEFT(LTRIM(@ChiTietJson), 1) <> N'['
            THROW 50031, N'Chi tiết nhận hàng phải là mảng JSON hợp lệ.', 1;
        IF EXISTS (
            SELECT 1
            FROM OPENJSON(@ChiTietJson) WITH (MaSP NVARCHAR(30))
            WHERE NULLIF(LTRIM(RTRIM(MaSP)), N'') IS NULL
        )
            THROW 50031, N'Mỗi dòng chi tiết nhận hàng phải có MaSP hợp lệ.', 1;
        IF EXISTS (
            SELECT LTRIM(RTRIM(MaSP))
            FROM OPENJSON(@ChiTietJson) WITH (MaSP NVARCHAR(30))
            GROUP BY LTRIM(RTRIM(MaSP))
            HAVING COUNT(*) > 1
        )
            THROW 50031, N'Mỗi sản phẩm chỉ được xuất hiện một lần trong chi tiết nhận hàng.', 1;
        INSERT INTO @Nhan (MaSP, SoLuongNhan, LyDoChenhLech)
        SELECT LTRIM(RTRIM(MaSP)), SoLuongNhan, LyDoChenhLech
        FROM OPENJSON(@ChiTietJson) WITH (MaSP NVARCHAR(30), SoLuongNhan DECIMAL(18,3), LyDoChenhLech NVARCHAR(255));
    END;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @KhoNhan = MaKhoNhan, @TrangThai = TrangThai, @SoCT = SoChungTu
        FROM dbo.PhieuDieuChuyen WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuDC = @MaPhieuDC;

        IF @TrangThai IS NULL              THROW 50002, N'Không tìm thấy phiếu điều chuyển.', 1;
        IF @TrangThai <> N'DANG_VAN_CHUYEN'
            THROW 50003, N'BR07: Phiếu phải đang vận chuyển mới được xác nhận nhận.', 1;
        IF dbo.fn_LaQuanLyKho(@Nguoi, @KhoNhan) = 0
            THROW 50005, N'BR06: Chỉ Quản lý kho của kho nhận được xác nhận nhận hàng.', 1;
        IF EXISTS (SELECT 1 FROM @Nhan n WHERE NOT EXISTS
                   (SELECT 1 FROM dbo.ChiTietDieuChuyen ct WHERE ct.MaPhieuDC = @MaPhieuDC AND ct.MaSP = n.MaSP))
            THROW 50031, N'Có sản phẩm không nằm trong phiếu điều chuyển.', 1;
        IF EXISTS (SELECT 1 FROM @Nhan WHERE SoLuongNhan IS NULL OR SoLuongNhan < 0)
            THROW 50025, N'Số lượng nhận phải lớn hơn hoặc bằng 0.', 1;
        IF EXISTS (
            SELECT 1
            FROM @Nhan n
            JOIN dbo.ChiTietDieuChuyen ct
                ON ct.MaPhieuDC = @MaPhieuDC AND ct.MaSP = n.MaSP
            WHERE n.SoLuongNhan > ct.SoLuongXuat
        )
            THROW 50025, N'BR06: Số lượng nhận không được vượt quá số lượng xuất.', 1;

        UPDATE ct
        SET SoLuongNhan   = COALESCE(n.SoLuongNhan, ct.SoLuongNhan, ct.SoLuongXuat),
            LyDoChenhLech = COALESCE(NULLIF(LTRIM(RTRIM(n.LyDoChenhLech)), N''), ct.LyDoChenhLech)
        FROM dbo.ChiTietDieuChuyen ct
        LEFT JOIN @Nhan n ON n.MaSP = ct.MaSP
        WHERE ct.MaPhieuDC = @MaPhieuDC;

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
            EXEC dbo.usp_BienDongTon @MaSP, @KhoNhan, @SL, N'DIEU_CHUYEN_VAO', @SoCT, @Nguoi;
            FETCH NEXT FROM c INTO @MaSP, @SL;
        END;
        CLOSE c; DEALLOCATE c;

        UPDATE dbo.PhieuDieuChuyen
        SET TrangThai = N'HOAN_TAT', NgayNhan = SYSDATETIME(), NguoiXacNhan = @Nguoi
        WHERE MaPhieuDC = @MaPhieuDC;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
