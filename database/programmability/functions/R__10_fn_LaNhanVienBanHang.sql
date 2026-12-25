-- functions/R__10_fn_LaNhanVienBanHang.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Người được lập hóa đơn và tạo yêu cầu hủy / đổi trả tại @MaKho: vai trò NV_BAN_HANG, được phân công tại kho.
CREATE OR ALTER FUNCTION dbo.fn_LaNhanVienBanHang(@MaNV INT, @MaKho NVARCHAR(10))
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1
                             FROM dbo.PhanCongKho pc
                             JOIN dbo.NhanVien nv ON nv.MaNV = pc.MaNV
                             WHERE pc.MaNV = @MaNV AND pc.MaKho = @MaKho
                               AND nv.MaVaiTro = N'NV_BAN_HANG' AND nv.TrangThai = 1)
                THEN 1 ELSE 0 END;
END;
GO
