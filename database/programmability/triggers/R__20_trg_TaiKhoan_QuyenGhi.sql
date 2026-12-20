-- triggers/R__20_trg_TaiKhoan_QuyenGhi.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Quyền trên TaiKhoan khi ghi qua ứng dụng (role r_UngDung):
--   QUAN_TRI : tạo tài khoản, khóa / mở khóa, đặt lại mật khẩu (MatKhauBam đã băm BCrypt ở backend)
--   Người khác: chỉ được đổi MatKhauBam của CHÍNH MÌNH (usp_TaiKhoan_DoiMatKhau), không đổi gì khác.
CREATE OR ALTER TRIGGER dbo.trg_TaiKhoan_QuyenGhi
ON dbo.TaiKhoan
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;
    IF IS_ROLEMEMBER(N'r_UngDung') = 1 AND ISNULL(dbo.fn_VaiTroHienTai(), N'') <> N'QUAN_TRI'
       AND (   NOT EXISTS (SELECT 1 FROM inserted) OR NOT EXISTS (SELECT 1 FROM deleted)
            OR EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.MaTaiKhoan = i.MaTaiKhoan
                       WHERE i.MaNV <> ISNULL(dbo.fn_MaNVHienTai(), -1)
                          OR i.MaNV <> d.MaNV OR i.TenDangNhap <> d.TenDangNhap OR i.TrangThai <> d.TrangThai))
        THROW 50132, N'Chỉ Quản trị viên được quản lý tài khoản; người dùng chỉ được đổi mật khẩu của chính mình.', 1;
END;
GO
