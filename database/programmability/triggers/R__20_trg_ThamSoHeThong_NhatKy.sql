-- triggers/R__20_trg_ThamSoHeThong_NhatKy.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR10, UC06: mọi thay đổi tham số hệ thống đều được ghi nhật ký.
CREATE OR ALTER TRIGGER dbo.trg_ThamSoHeThong_NhatKy
ON dbo.ThamSoHeThong
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi)
    SELECT dbo.fn_TenDangNhap(dbo.fn_MaNVHienTai()), N'dbo.ThamSoHeThong',
           CASE WHEN d.TenThamSo IS NULL THEN N'INSERT' WHEN i.TenThamSo IS NULL THEN N'DELETE' ELSE N'UPDATE' END,
           CONCAT(N'TenThamSo=', COALESCE(i.TenThamSo, d.TenThamSo)),
           CASE WHEN d.TenThamSo IS NOT NULL THEN (SELECT d.GiaTri AS GiaTri FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END,
           CASE WHEN i.TenThamSo IS NOT NULL THEN (SELECT i.GiaTri AS GiaTri FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END
    FROM inserted i
    FULL JOIN deleted d ON d.TenThamSo = i.TenThamSo
    WHERE d.TenThamSo IS NULL OR i.TenThamSo IS NULL OR d.GiaTri <> i.GiaTri;
END;
GO
