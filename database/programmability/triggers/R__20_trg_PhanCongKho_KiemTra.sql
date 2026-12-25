-- triggers/R__20_trg_PhanCongKho_KiemTra.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR09: chỉ phân công nhân viên vào kho thuộc chi nhánh của mình.
-- UC08: người được phân công QUAN_LY phải có vai trò QL_KHO.
-- Quyền: khi ứng dụng (role r_UngDung) ghi bảng này thì người của phiên phải là QUAN_TRI.
-- BR10: ghi nhật ký mọi thay đổi phân công (đây là thay đổi phân quyền).
CREATE OR ALTER TRIGGER dbo.trg_PhanCongKho_KiemTra
ON dbo.PhanCongKho
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;
    IF IS_ROLEMEMBER(N'r_UngDung') = 1 AND ISNULL(dbo.fn_VaiTroHienTai(), N'') <> N'QUAN_TRI'
        THROW 50130, N'Chỉ Quản trị viên được thay đổi phân công kho.', 1;
    IF EXISTS (SELECT 1 FROM inserted i
               JOIN dbo.NhanVien nv ON nv.MaNV = i.MaNV
               JOIN dbo.Kho k ON k.MaKho = i.MaKho
               WHERE nv.MaChiNhanh IS NULL OR nv.MaChiNhanh <> k.MaChiNhanh)
        THROW 50122, N'BR09: Chỉ được phân công nhân viên vào kho thuộc chi nhánh của mình.', 1;
    IF EXISTS (SELECT 1 FROM inserted i
               JOIN dbo.NhanVien nv ON nv.MaNV = i.MaNV
               WHERE i.LoaiPhanCong = N'QUAN_LY' AND nv.MaVaiTro <> N'QL_KHO')
        THROW 50123, N'UC08: Chỉ nhân viên có vai trò QL_KHO mới được phân công làm quản lý kho.', 1;

    INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi)
    SELECT dbo.fn_TenDangNhap(dbo.fn_MaNVHienTai()), N'dbo.PhanCongKho',
           CASE WHEN d.MaNV IS NULL THEN N'INSERT' WHEN i.MaNV IS NULL THEN N'DELETE' ELSE N'UPDATE' END,
           CONCAT(N'MaNV=', COALESCE(i.MaNV, d.MaNV), N';MaKho=', COALESCE(i.MaKho, d.MaKho)),
           CASE WHEN d.MaNV IS NOT NULL THEN CONCAT(N'{"LoaiPhanCong":"', d.LoaiPhanCong, N'"}') END,
           CASE WHEN i.MaNV IS NOT NULL THEN CONCAT(N'{"LoaiPhanCong":"', i.LoaiPhanCong, N'"}') END
    FROM inserted i
    FULL JOIN deleted d ON d.MaNV = i.MaNV AND d.MaKho = i.MaKho;
END;
GO
