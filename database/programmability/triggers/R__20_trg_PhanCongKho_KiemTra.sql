-- triggers/R__20_trg_PhanCongKho_KiemTra.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR09: chỉ phân công nhân viên vào kho thuộc chi nhánh của mình.
-- UC08: người được phân công QUAN_LY phải có vai trò QL_KHO.
CREATE OR ALTER TRIGGER dbo.trg_PhanCongKho_KiemTra
ON dbo.PhanCongKho
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i
               JOIN dbo.NhanVien nv ON nv.MaNV = i.MaNV
               JOIN dbo.Kho k ON k.MaKho = i.MaKho
               WHERE nv.MaChiNhanh IS NULL OR nv.MaChiNhanh <> k.MaChiNhanh)
        THROW 50122, N'BR09: Chỉ được phân công nhân viên vào kho thuộc chi nhánh của mình.', 1;
    IF EXISTS (SELECT 1 FROM inserted i
               JOIN dbo.NhanVien nv ON nv.MaNV = i.MaNV
               WHERE i.LoaiPhanCong = N'QUAN_LY' AND nv.MaVaiTro <> N'QL_KHO')
        THROW 50123, N'UC08: Chỉ nhân viên có vai trò QL_KHO mới được phân công làm quản lý kho.', 1;
END;
GO
