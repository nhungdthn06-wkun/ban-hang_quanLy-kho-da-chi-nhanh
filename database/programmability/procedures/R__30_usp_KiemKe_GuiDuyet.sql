-- procedures/R__30_usp_KiemKe_GuiDuyet.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
CREATE OR ALTER PROCEDURE dbo.usp_KiemKe_GuiDuyet
    @MaPhieuKK INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.PhieuKiemKe WHERE MaPhieuKK = @MaPhieuKK AND TrangThai = N'DANG_KIEM_KE')
        THROW 50003, N'BR07: Chỉ gửi duyệt được phiếu kiểm kê đang kiểm kê.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ChiTietKiemKe WHERE MaPhieuKK = @MaPhieuKK AND SoLuongThucTe IS NULL)
        THROW 50013, N'Còn sản phẩm chưa nhập số lượng thực tế.', 1;
    UPDATE dbo.PhieuKiemKe SET TrangThai = N'CHO_DUYET' WHERE MaPhieuKK = @MaPhieuKK;
END;
GO
