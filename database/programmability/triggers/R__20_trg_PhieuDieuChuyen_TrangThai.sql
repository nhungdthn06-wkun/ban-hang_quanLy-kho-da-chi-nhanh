-- triggers/R__20_trg_PhieuDieuChuyen_TrangThai.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
CREATE OR ALTER TRIGGER dbo.trg_PhieuDieuChuyen_TrangThai
ON dbo.PhieuDieuChuyen
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.MaPhieuDC = i.MaPhieuDC
               WHERE dbo.fn_ChuyenTrangThaiHopLe(N'DC', d.TrangThai, i.TrangThai) = 0)
        THROW 50112, N'BR07: Chuyển trạng thái phiếu điều chuyển không hợp lệ.', 1;

    INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi)
    SELECT dbo.fn_TenDangNhap(CASE WHEN i.TrangThai IN (N'DA_DUYET', N'TU_CHOI') THEN i.NguoiDuyet
                                   ELSE dbo.fn_MaNVHienTai() END), N'PhieuDieuChuyen',
           CASE i.TrangThai WHEN N'DA_DUYET' THEN N'DUYET' WHEN N'TU_CHOI' THEN N'TU_CHOI' ELSE N'HUY' END,
           i.SoChungTu, d.TrangThai, i.TrangThai
    FROM inserted i JOIN deleted d ON d.MaPhieuDC = i.MaPhieuDC
    WHERE i.TrangThai <> d.TrangThai AND i.TrangThai IN (N'DA_DUYET', N'TU_CHOI', N'HUY');
END;
GO
