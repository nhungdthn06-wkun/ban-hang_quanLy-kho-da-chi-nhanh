-- procedures/R__30_usp_DieuChuyen_Duyet.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC09: CHỈ Quản lý kho của KHO XUẤT duyệt / từ chối, kể cả khi kho nhận ở chi nhánh khác.
-- QL chi nhánh không duyệt thay. BR13 người duyệt khác người lập. Duyệt chưa làm đổi tồn kho.
CREATE OR ALTER PROCEDURE dbo.usp_DieuChuyen_Duyet
    @MaPhieuDC INT,
    @DongY     BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @KhoXuat NVARCHAR(10), @NguoiLap INT, @TrangThai NVARCHAR(20);
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @KhoXuat = MaKhoXuat, @NguoiLap = NguoiLap, @TrangThai = TrangThai
        FROM dbo.PhieuDieuChuyen WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuDC = @MaPhieuDC;

        IF @TrangThai IS NULL           THROW 50002, N'Không tìm thấy phiếu điều chuyển.', 1;
        IF @TrangThai <> N'CHO_DUYET'   THROW 50003, N'BR07: Phiếu không ở trạng thái chờ duyệt.', 1;
        IF @Nguoi = @NguoiLap           THROW 50004, N'BR13: Người duyệt phải khác người lập.', 1;
        IF dbo.fn_LaQuanLyKho(@Nguoi, @KhoXuat) = 0
            THROW 50005, N'UC09: Chỉ Quản lý kho của kho xuất được duyệt phiếu điều chuyển.', 1;

        UPDATE dbo.PhieuDieuChuyen
        SET TrangThai = CASE WHEN @DongY = 1 THEN N'DA_DUYET' ELSE N'TU_CHOI' END,
            NguoiDuyet = @Nguoi, NgayDuyet = SYSDATETIME()
        WHERE MaPhieuDC = @MaPhieuDC;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
