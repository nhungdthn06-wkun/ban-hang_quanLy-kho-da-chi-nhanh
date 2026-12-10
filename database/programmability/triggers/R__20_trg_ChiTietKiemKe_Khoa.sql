-- triggers/R__20_trg_ChiTietKiemKe_Khoa.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR07: chỉ nhập số lượng thực tế khi phiếu kiểm kê còn DANG_KIEM_KE.
CREATE OR ALTER TRIGGER dbo.trg_ChiTietKiemKe_Khoa
ON dbo.ChiTietKiemKe
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM (SELECT MaPhieuKK FROM inserted UNION SELECT MaPhieuKK FROM deleted) x
               JOIN dbo.PhieuKiemKe p ON p.MaPhieuKK = x.MaPhieuKK
               WHERE p.TrangThai <> N'DANG_KIEM_KE')
        THROW 50104, N'BR07: Chỉ được sửa chi tiết khi phiếu kiểm kê đang kiểm kê.', 1;
    -- Tồn sổ do hệ thống chụp lúc tạo phiếu, người dùng không được sửa
    IF UPDATE(SoLuongSo) AND EXISTS (SELECT 1 FROM deleted)
        THROW 50105, N'BR07: Không được sửa số lượng theo sổ của phiếu kiểm kê.', 1;
END;
GO
