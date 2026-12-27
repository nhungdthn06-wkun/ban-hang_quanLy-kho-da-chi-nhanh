-- functions/R__10_fn_KhoDuocXem.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR09 - phạm vi XEM dữ liệu theo kho (không phải quyền duyệt):
--   QUAN_TRI     : mọi kho (quản lý dữ liệu toàn hệ thống)
--   QL_CHI_NHANH : các kho thuộc chi nhánh của mình (xem báo cáo, duyệt yêu cầu hủy/đổi trả)
--   QL_KHO, NV_KHO, NV_BAN_HANG : chỉ các kho được phân công trong PhanCongKho
-- Nhân viên hoặc tài khoản bị khóa thì không thấy kho nào.
CREATE OR ALTER FUNCTION dbo.fn_KhoDuocXem(@MaNV INT)
RETURNS TABLE
AS
RETURN
    SELECT k.MaKho
    FROM dbo.Kho k
    JOIN dbo.NhanVien nv ON nv.MaNV = @MaNV AND nv.TrangThai = 1
    JOIN dbo.TaiKhoan tk ON tk.MaNV = nv.MaNV AND tk.TrangThai = 1
    WHERE nv.MaVaiTro = N'QUAN_TRI'
       OR (nv.MaVaiTro = N'QL_CHI_NHANH' AND k.MaChiNhanh = nv.MaChiNhanh)
       OR (nv.MaVaiTro IN (N'QL_KHO', N'NV_KHO', N'NV_BAN_HANG')
           AND EXISTS (SELECT 1 FROM dbo.PhanCongKho pc WHERE pc.MaNV = nv.MaNV AND pc.MaKho = k.MaKho));
GO
