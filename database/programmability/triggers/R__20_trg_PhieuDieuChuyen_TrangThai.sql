-- triggers/R__20_trg_PhieuDieuChuyen_TrangThai.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR07 + BR10 cho phiếu điều chuyển. Ghi đúng người ở từng bước:
--   CHO_DUYET (người lập gửi) UPDATE | DA_DUYET (QL kho xuất) DUYET | TU_CHOI | HUY
--   DANG_VAN_CHUYEN (người xuất hàng ở kho xuất) UPDATE | HOAN_TAT (QL kho nhận xác nhận) DUYET
-- Biến động tồn ở hai kho được ghi riêng trong GiaoDichTonKho (DIEU_CHUYEN_RA / DIEU_CHUYEN_VAO).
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
    SELECT dbo.fn_TenDangNhap(dbo.fn_MaNVHienTai()), N'dbo.PhieuDieuChuyen',
           CASE i.TrangThai WHEN N'DA_DUYET' THEN N'DUYET' WHEN N'HOAN_TAT' THEN N'DUYET'
                            WHEN N'TU_CHOI' THEN N'TU_CHOI' WHEN N'HUY' THEN N'HUY' ELSE N'UPDATE' END,
           CONCAT(N'SoChungTu=', i.SoChungTu),
           CONCAT(N'{"TrangThai":"', d.TrangThai, N'"}'),
           CONCAT(N'{"TrangThai":"', i.TrangThai, N'","MaKhoXuat":"', i.MaKhoXuat, N'","MaKhoNhan":"', i.MaKhoNhan, N'"}')
    FROM inserted i JOIN deleted d ON d.MaPhieuDC = i.MaPhieuDC
    WHERE i.TrangThai <> d.TrangThai;
END;
GO
