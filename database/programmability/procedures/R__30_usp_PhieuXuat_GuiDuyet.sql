-- procedures/R__30_usp_PhieuXuat_GuiDuyet.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
CREATE OR ALTER PROCEDURE dbo.usp_PhieuXuat_GuiDuyet
    @MaPhieuXuat INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.PhieuXuat WHERE MaPhieuXuat = @MaPhieuXuat AND TrangThai = N'NHAP')
        THROW 50003, N'BR07: Chỉ gửi duyệt được phiếu xuất đang ở trạng thái NHAP.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.ChiTietPhieuXuat WHERE MaPhieuXuat = @MaPhieuXuat)
        THROW 50010, N'Phiếu xuất chưa có dòng sản phẩm.', 1;
    UPDATE dbo.PhieuXuat SET TrangThai = N'CHO_DUYET' WHERE MaPhieuXuat = @MaPhieuXuat;
END;
GO
