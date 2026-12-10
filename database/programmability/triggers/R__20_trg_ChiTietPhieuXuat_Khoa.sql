-- triggers/R__20_trg_ChiTietPhieuXuat_Khoa.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR07: phiếu xuất đã gửi duyệt / đã chốt thì không sửa được chi tiết.
CREATE OR ALTER TRIGGER dbo.trg_ChiTietPhieuXuat_Khoa
ON dbo.ChiTietPhieuXuat
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM (SELECT MaPhieuXuat FROM inserted UNION SELECT MaPhieuXuat FROM deleted) x
               JOIN dbo.PhieuXuat p ON p.MaPhieuXuat = x.MaPhieuXuat
               WHERE p.TrangThai <> N'NHAP')
        THROW 50103, N'BR07: Chỉ được sửa chi tiết khi phiếu xuất ở trạng thái NHAP.', 1;
END;
GO
