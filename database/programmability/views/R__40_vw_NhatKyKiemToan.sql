-- views/R__40_vw_NhatKyKiemToan.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR10: tra cứu nhật ký kiểm toán - chỉ Quản trị viên.
CREATE OR ALTER VIEW dbo.vw_NhatKyKiemToan
AS
SELECT n.MaNhatKy, n.ThoiGian, n.NguoiThucHien, n.TenBang, n.HanhDong, n.KhoaBanGhi, n.GiaTriCu, n.GiaTriMoi
FROM dbo.NhatKyKiemToan n
WHERE EXISTS (SELECT 1 FROM dbo.fn_NguoiDungHienTai() u WHERE u.MaVaiTro = N'QUAN_TRI');
GO
