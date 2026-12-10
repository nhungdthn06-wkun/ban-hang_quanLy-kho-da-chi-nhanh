-- triggers/R__20_trg_ChiTietHoaDon_TongTien.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR05: TongTien của hóa đơn luôn bằng SUM(ThanhTien) của các dòng chi tiết.
-- BR07: chỉ được thêm, sửa, xóa dòng khi hóa đơn còn ở trạng thái NHAP.
CREATE OR ALTER TRIGGER dbo.trg_ChiTietHoaDon_TongTien
ON dbo.ChiTietHoaDon
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;

    IF EXISTS (SELECT 1
               FROM (SELECT MaHoaDon FROM inserted UNION SELECT MaHoaDon FROM deleted) x
               JOIN dbo.HoaDon h ON h.MaHoaDon = x.MaHoaDon
               WHERE h.TrangThai <> N'NHAP')
        THROW 50101, N'BR07: Chỉ được sửa chi tiết khi hóa đơn ở trạng thái NHAP.', 1;

    UPDATE h
    SET TongTien = ISNULL((SELECT SUM(ct.ThanhTien) FROM dbo.ChiTietHoaDon ct WHERE ct.MaHoaDon = h.MaHoaDon), 0)
    FROM dbo.HoaDon h
    WHERE h.MaHoaDon IN (SELECT MaHoaDon FROM inserted UNION SELECT MaHoaDon FROM deleted);
END;
GO
