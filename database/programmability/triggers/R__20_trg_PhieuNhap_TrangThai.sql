-- triggers/R__20_trg_PhieuNhap_TrangThai.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR07: không cho chuyển trạng thái sai thứ tự.
-- BR10: mọi lần đổi trạng thái đều ghi NhatKyKiemToan, người thực hiện = người của phiên đã xác thực
--       (gửi duyệt: người lập; duyệt / từ chối: QL kho; hủy: người hủy). Định dạng giống seed của nhóm:
--       TenBang 'dbo.PhieuNhap', KhoaBanGhi 'SoChungTu=...', giá trị dạng JSON {"TrangThai":"..."}.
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
    SELECT dbo.fn_TenDangNhap(dbo.fn_MaNVHienTai()), N'dbo.PhieuNhap',
           CASE i.TrangThai WHEN N'HOAN_TAT' THEN N'DUYET' WHEN N'TU_CHOI' THEN N'TU_CHOI'
                            WHEN N'HUY' THEN N'HUY' ELSE N'UPDATE' END,
           CONCAT(N'SoChungTu=', i.SoChungTu),
           CONCAT(N'{"TrangThai":"', d.TrangThai, N'"}'), CONCAT(N'{"TrangThai":"', i.TrangThai, N'"}')
    FROM inserted i JOIN deleted d ON d.MaPhieuNhap = i.MaPhieuNhap
    WHERE i.TrangThai <> d.TrangThai;
END;
GO
