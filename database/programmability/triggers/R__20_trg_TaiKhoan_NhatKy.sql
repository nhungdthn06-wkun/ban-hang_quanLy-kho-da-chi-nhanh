-- triggers/R__20_trg_TaiKhoan_NhatKy.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR10, BR12: ghi nhật ký khi tạo tài khoản, khóa / mở khóa, đổi mật khẩu.
-- Không bao giờ ghi giá trị MatKhauBam vào nhật ký.
CREATE OR ALTER TRIGGER dbo.trg_TaiKhoan_NhatKy
ON dbo.TaiKhoan
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi)
    SELECT dbo.fn_TenDangNhap(dbo.fn_MaNVHienTai()), N'dbo.TaiKhoan',
           CASE WHEN d.MaTaiKhoan IS NULL THEN N'INSERT' ELSE N'UPDATE' END,
           CONCAT(N'TenDangNhap=', i.TenDangNhap),
           CASE WHEN d.MaTaiKhoan IS NOT NULL THEN CONCAT(N'{"TrangThai":', d.TrangThai, N'}') END,
           CONCAT(N'{"TrangThai":', i.TrangThai,
                  CASE WHEN d.MaTaiKhoan IS NOT NULL AND d.MatKhauBam <> i.MatKhauBam
                       THEN N',"DoiMatKhau":true' ELSE N'' END, N'}')
    FROM inserted i
    LEFT JOIN deleted d ON d.MaTaiKhoan = i.MaTaiKhoan
    WHERE d.MaTaiKhoan IS NULL OR d.TrangThai <> i.TrangThai OR d.MatKhauBam <> i.MatKhauBam;
END;
GO
