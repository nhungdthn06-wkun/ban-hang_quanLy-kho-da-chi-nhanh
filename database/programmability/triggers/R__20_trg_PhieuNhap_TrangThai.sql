-- triggers/R__20_trg_PhieuNhap_TrangThai.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR07: không cho chuyển trạng thái sai thứ tự. BR10: ghi nhật ký khi duyệt, từ chối, hủy.
CREATE OR ALTER TRIGGER dbo.trg_PhieuNhap_TrangThai
ON dbo.PhieuNhap
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.MaPhieuNhap = i.MaPhieuNhap
               WHERE dbo.fn_ChuyenTrangThaiHopLe(N'PHIEU', d.TrangThai, i.TrangThai) = 0)
        THROW 50110, N'BR07: Chuyển trạng thái phiếu nhập không hợp lệ.', 1;

    INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi)
    SELECT dbo.fn_TenDangNhap(COALESCE(i.NguoiDuyet, dbo.fn_MaNVHienTai())), N'PhieuNhap',
           CASE i.TrangThai WHEN N'HOAN_TAT' THEN N'DUYET' WHEN N'TU_CHOI' THEN N'TU_CHOI' ELSE N'HUY' END,
           i.SoChungTu, d.TrangThai, i.TrangThai
    FROM inserted i JOIN deleted d ON d.MaPhieuNhap = i.MaPhieuNhap
    WHERE i.TrangThai <> d.TrangThai AND i.TrangThai IN (N'HOAN_TAT', N'TU_CHOI', N'HUY');
END;
GO
