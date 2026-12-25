-- triggers/R__20_trg_PhieuXuat_TrangThai.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR07 + BR10: như trg_PhieuNhap_TrangThai.
CREATE OR ALTER TRIGGER dbo.trg_PhieuXuat_TrangThai
ON dbo.PhieuXuat
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.MaPhieuXuat = i.MaPhieuXuat
               WHERE dbo.fn_ChuyenTrangThaiHopLe(N'PHIEU', d.TrangThai, i.TrangThai) = 0)
        THROW 50111, N'BR07: Chuyển trạng thái phiếu xuất không hợp lệ.', 1;

    INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi)
    SELECT dbo.fn_TenDangNhap(dbo.fn_MaNVHienTai()), N'dbo.PhieuXuat',
           CASE i.TrangThai WHEN N'HOAN_TAT' THEN N'DUYET' WHEN N'TU_CHOI' THEN N'TU_CHOI'
                            WHEN N'HUY' THEN N'HUY' ELSE N'UPDATE' END,
           CONCAT(N'SoChungTu=', i.SoChungTu),
           CONCAT(N'{"TrangThai":"', d.TrangThai, N'"}'), CONCAT(N'{"TrangThai":"', i.TrangThai, N'"}')
    FROM inserted i JOIN deleted d ON d.MaPhieuXuat = i.MaPhieuXuat
    WHERE i.TrangThai <> d.TrangThai;
END;
GO
