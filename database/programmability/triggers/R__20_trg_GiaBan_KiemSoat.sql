-- triggers/R__20_trg_GiaBan_KiemSoat.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR02: chỉ Quản trị viên được thiết lập / cập nhật giá bán.
-- BR10: mỗi lần đổi giá ghi giá cũ, giá mới vào nhật ký (lịch sử đầy đủ còn có ở GiaBanLichSu).
CREATE OR ALTER TRIGGER dbo.trg_GiaBan_KiemSoat
ON dbo.GiaBan
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;
    IF EXISTS (SELECT 1 FROM inserted i
               LEFT JOIN dbo.NhanVien nv ON nv.MaNV = i.NguoiCapNhat
               WHERE nv.MaVaiTro IS NULL OR nv.MaVaiTro <> N'QUAN_TRI' OR nv.TrangThai = 0)
        THROW 50120, N'BR02: Chỉ Quản trị viên được thiết lập hoặc cập nhật giá bán.', 1;

    INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi)
    SELECT dbo.fn_TenDangNhap(i.NguoiCapNhat), N'dbo.GiaBan',
           CASE WHEN d.MaSP IS NULL THEN N'INSERT' ELSE N'UPDATE' END,
           CONCAT(N'MaSP=', i.MaSP),
           CASE WHEN d.MaSP IS NOT NULL THEN CONCAT(N'{"GiaBan":', d.GiaBan, N'}') END,
           CONCAT(N'{"GiaBan":', i.GiaBan, N'}')
    FROM inserted i
    LEFT JOIN deleted d ON d.MaSP = i.MaSP
    WHERE d.MaSP IS NULL OR d.GiaBan <> i.GiaBan;
END;
GO
