-- functions/R__10_fn_LaQuanLyKho.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Quản lý kho của @MaKho: được phân công QUAN_LY tại kho đó (mỗi kho đúng 1 người, UQ_PhanCongKho_QuanLy_MoiKho)
-- và đang có vai trò QL_KHO. Đây là người DUY NHẤT duyệt phiếu nhập / xuất / kiểm kê, duyệt điều chuyển
-- (kho xuất) và xác nhận nhận hàng điều chuyển (kho nhận). QL chi nhánh không duyệt thay.
CREATE OR ALTER FUNCTION dbo.fn_LaQuanLyKho(@MaNV INT, @MaKho NVARCHAR(10))
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1
                             FROM dbo.PhanCongKho pc
                             JOIN dbo.NhanVien nv ON nv.MaNV = pc.MaNV
                             WHERE pc.MaNV = @MaNV AND pc.MaKho = @MaKho
                               AND pc.LoaiPhanCong = N'QUAN_LY'
                               AND nv.MaVaiTro = N'QL_KHO' AND nv.TrangThai = 1)
                THEN 1 ELSE 0 END;
END;
GO
