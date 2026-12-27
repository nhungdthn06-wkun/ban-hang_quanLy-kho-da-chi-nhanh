-- triggers/R__20_trg_YeuCauHuyDoiTra_TrangThai.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR07 + BR10 cho yêu cầu hủy / đổi trả (người ghi nhật ký = QL chi nhánh đã duyệt / từ chối).
CREATE OR ALTER TRIGGER dbo.trg_YeuCauHuyDoiTra_TrangThai
ON dbo.YeuCauHuyDoiTra
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.MaYeuCau = i.MaYeuCau
               WHERE dbo.fn_ChuyenTrangThaiHopLe(N'YC', d.TrangThai, i.TrangThai) = 0)
        THROW 50115, N'BR07: Chuyển trạng thái yêu cầu hủy/đổi trả không hợp lệ.', 1;

    INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi)
    SELECT dbo.fn_TenDangNhap(dbo.fn_MaNVHienTai()), N'dbo.YeuCauHuyDoiTra',
           CASE i.TrangThai WHEN N'DA_DUYET' THEN N'DUYET' ELSE N'TU_CHOI' END,
           CONCAT(N'MaYeuCau=', i.MaYeuCau, N';MaHoaDon=', i.MaHoaDon),
           CONCAT(N'{"TrangThai":"', d.TrangThai, N'"}'),
           CONCAT(N'{"TrangThai":"', i.TrangThai, N'","LoaiYeuCau":"', i.LoaiYeuCau, N'"}')
    FROM inserted i JOIN deleted d ON d.MaYeuCau = i.MaYeuCau
    WHERE i.TrangThai <> d.TrangThai;
END;
GO
