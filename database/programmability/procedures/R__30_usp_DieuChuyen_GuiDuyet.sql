-- procedures/R__30_usp_DieuChuyen_GuiDuyet.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
CREATE OR ALTER PROCEDURE dbo.usp_DieuChuyen_GuiDuyet
    @MaPhieuDC INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @MaPhieuDC AND TrangThai = N'NHAP')
        THROW 50003, N'BR07: Chỉ gửi duyệt được phiếu điều chuyển đang ở trạng thái NHAP.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.ChiTietDieuChuyen WHERE MaPhieuDC = @MaPhieuDC)
        THROW 50010, N'Phiếu điều chuyển chưa có dòng sản phẩm.', 1;
    UPDATE dbo.PhieuDieuChuyen SET TrangThai = N'CHO_DUYET' WHERE MaPhieuDC = @MaPhieuDC;
END;
GO
