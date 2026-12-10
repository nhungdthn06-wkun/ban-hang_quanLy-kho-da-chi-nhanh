-- triggers/R__20_trg_PhieuKiemKe_TrangThai.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
CREATE OR ALTER TRIGGER dbo.trg_PhieuKiemKe_TrangThai
ON dbo.PhieuKiemKe
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.MaPhieuKK = i.MaPhieuKK
               WHERE dbo.fn_ChuyenTrangThaiHopLe(N'KK', d.TrangThai, i.TrangThai) = 0)
        THROW 50113, N'BR07: Chuyển trạng thái phiếu kiểm kê không hợp lệ.', 1;

    INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi)
    SELECT dbo.fn_TenDangNhap(i.NguoiDuyet), N'PhieuKiemKe',
           CASE i.TrangThai WHEN N'HOAN_TAT' THEN N'DUYET' ELSE N'TU_CHOI' END,
           i.SoChungTu, d.TrangThai, i.TrangThai
    FROM inserted i JOIN deleted d ON d.MaPhieuKK = i.MaPhieuKK
    WHERE i.TrangThai <> d.TrangThai AND i.TrangThai IN (N'HOAN_TAT', N'TU_CHOI');
END;
GO
