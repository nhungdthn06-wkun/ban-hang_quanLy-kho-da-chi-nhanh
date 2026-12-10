-- triggers/R__20_trg_ChiTietPhieuNhap_Khoa.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR07: phiếu nhập đã gửi duyệt / đã chốt thì không sửa được chi tiết.
CREATE OR ALTER TRIGGER dbo.trg_ChiTietPhieuNhap_Khoa
ON dbo.ChiTietPhieuNhap
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM (SELECT MaPhieuNhap FROM inserted UNION SELECT MaPhieuNhap FROM deleted) x
               JOIN dbo.PhieuNhap p ON p.MaPhieuNhap = x.MaPhieuNhap
               WHERE p.TrangThai <> N'NHAP')
        THROW 50102, N'BR07: Chỉ được sửa chi tiết khi phiếu nhập ở trạng thái NHAP.', 1;
END;
GO
