-- triggers/R__20_trg_NhanVien_QuyenGhi.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Quyền: chỉ Quản trị viên được thêm / sửa nhân viên (vai trò, chi nhánh, trạng thái) qua ứng dụng.
-- BR10: ghi nhật ký thay đổi vai trò, chi nhánh, trạng thái (thay đổi phân quyền).
CREATE OR ALTER TRIGGER dbo.trg_NhanVien_QuyenGhi
ON dbo.NhanVien
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;
    IF IS_ROLEMEMBER(N'r_UngDung') = 1 AND ISNULL(dbo.fn_VaiTroHienTai(), N'') <> N'QUAN_TRI'
        THROW 50130, N'Chỉ Quản trị viên được thêm / sửa nhân viên.', 1;

    INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi)
    SELECT dbo.fn_TenDangNhap(dbo.fn_MaNVHienTai()), N'dbo.NhanVien',
           CASE WHEN d.MaNV IS NULL THEN N'INSERT' WHEN i.MaNV IS NULL THEN N'DELETE' ELSE N'UPDATE' END,
           CONCAT(N'MaNV=', COALESCE(i.MaNV, d.MaNV)),
           CASE WHEN d.MaNV IS NOT NULL THEN (SELECT d.MaVaiTro, d.MaChiNhanh, d.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END,
           CASE WHEN i.MaNV IS NOT NULL THEN (SELECT i.MaVaiTro, i.MaChiNhanh, i.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END
    FROM inserted i
    FULL JOIN deleted d ON d.MaNV = i.MaNV
    WHERE d.MaNV IS NULL OR i.MaNV IS NULL
       OR d.MaVaiTro <> i.MaVaiTro OR d.TrangThai <> i.TrangThai
       OR ISNULL(d.MaChiNhanh, N'') <> ISNULL(i.MaChiNhanh, N'');
END;
GO
