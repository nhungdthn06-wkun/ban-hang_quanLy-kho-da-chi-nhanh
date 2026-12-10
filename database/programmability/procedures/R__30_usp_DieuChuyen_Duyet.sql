-- procedures/R__30_usp_DieuChuyen_Duyet.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC09: cùng chi nhánh thì Quản lý kho nguồn duyệt; khác chi nhánh thì Quản lý chi nhánh có kho nguồn duyệt.
CREATE OR ALTER PROCEDURE dbo.usp_DieuChuyen_Duyet
    @MaPhieuDC  INT,
    @NguoiDuyet INT,
    @DongY      BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @KhoXuat NVARCHAR(10), @NguoiLap INT, @TrangThai NVARCHAR(20), @CungCN BIT;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @KhoXuat = p.MaKhoXuat, @NguoiLap = p.NguoiLap, @TrangThai = p.TrangThai,
               @CungCN = CASE WHEN kx.MaChiNhanh = kn.MaChiNhanh THEN 1 ELSE 0 END
        FROM dbo.PhieuDieuChuyen p WITH (UPDLOCK, ROWLOCK)
        JOIN dbo.Kho kx ON kx.MaKho = p.MaKhoXuat
        JOIN dbo.Kho kn ON kn.MaKho = p.MaKhoNhan
        WHERE p.MaPhieuDC = @MaPhieuDC;

        IF @TrangThai IS NULL           THROW 50002, N'Không tìm thấy phiếu điều chuyển.', 1;
        IF @TrangThai <> N'CHO_DUYET'   THROW 50003, N'BR07: Phiếu không ở trạng thái chờ duyệt.', 1;
        IF @NguoiDuyet = @NguoiLap      THROW 50004, N'BR13: Người duyệt phải khác người lập.', 1;
        IF (@CungCN = 1 AND dbo.fn_LaQuanLyKho(@NguoiDuyet, @KhoXuat) = 0)
           OR (@CungCN = 0 AND dbo.fn_LaQuanLyChiNhanhCuaKho(@NguoiDuyet, @KhoXuat) = 0)
            THROW 50005, N'UC09: Người duyệt không có thẩm quyền với kho nguồn.', 1;

        UPDATE dbo.PhieuDieuChuyen
        SET TrangThai = CASE WHEN @DongY = 1 THEN N'DA_DUYET' ELSE N'TU_CHOI' END,
            NguoiDuyet = @NguoiDuyet, NgayDuyet = SYSDATETIME()
        WHERE MaPhieuDC = @MaPhieuDC;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
