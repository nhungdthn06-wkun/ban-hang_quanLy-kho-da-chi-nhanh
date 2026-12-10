-- procedures/R__30_usp_DieuChuyen_Tao.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC09: lập phiếu điều chuyển giữa hai kho.
CREATE OR ALTER PROCEDURE dbo.usp_DieuChuyen_Tao
    @MaKhoXuat NVARCHAR(10), @MaKhoNhan NVARCHAR(10), @NguoiLap INT,
    @MaPhieuDC INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    -- Người lập phải liên quan tới một trong hai kho (được phân công, hoặc là QL chi nhánh của kho)
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_KhoDuocXem(@NguoiLap) WHERE MaKho IN (@MaKhoXuat, @MaKhoNhan))
        THROW 50009, N'BR09: Người lập không có quyền với kho xuất hoặc kho nhận.', 1;
    DECLARE @TienTo NVARCHAR(10) = ISNULL((SELECT GiaTri FROM dbo.ThamSoHeThong WHERE TenThamSo = N'TIEN_TO_PHIEU_DC'), N'DC');
    INSERT INTO dbo.PhieuDieuChuyen (SoChungTu, MaKhoXuat, MaKhoNhan, NguoiLap)
    VALUES (CONCAT(@TienTo, NEXT VALUE FOR dbo.seq_SoChungTu), @MaKhoXuat, @MaKhoNhan, @NguoiLap);
    SET @MaPhieuDC = SCOPE_IDENTITY();
END;
GO
