-- triggers/R__20_trg_HoaDon_TrangThai.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
CREATE OR ALTER TRIGGER dbo.trg_HoaDon_TrangThai
ON dbo.HoaDon
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.MaHoaDon = i.MaHoaDon
               WHERE dbo.fn_ChuyenTrangThaiHopLe(N'HD', d.TrangThai, i.TrangThai) = 0)
        THROW 50114, N'BR07: Chuyển trạng thái hóa đơn không hợp lệ.', 1;

    INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi)
    SELECT dbo.fn_TenDangNhap(dbo.fn_MaNVHienTai()), N'HoaDon', N'HUY',
           i.SoHoaDon, d.TrangThai, i.TrangThai
    FROM inserted i JOIN deleted d ON d.MaHoaDon = i.MaHoaDon
    WHERE i.TrangThai <> d.TrangThai AND i.TrangThai IN (N'DA_HUY', N'DA_DOI_TRA');
END;
GO
