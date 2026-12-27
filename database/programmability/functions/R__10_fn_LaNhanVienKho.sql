-- functions/R__10_fn_LaNhanVienKho.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Người được thao tác nghiệp vụ kho (lập phiếu, nhập số kiểm kê, xuất hàng điều chuyển) tại @MaKho:
-- vai trò NV_KHO hoặc QL_KHO VÀ được phân công tại kho đó. NV bán hàng dù được phân công cũng không được.
CREATE OR ALTER FUNCTION dbo.fn_LaNhanVienKho(@MaNV INT, @MaKho NVARCHAR(10))
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1
                             FROM dbo.PhanCongKho pc
                             JOIN dbo.NhanVien nv ON nv.MaNV = pc.MaNV
                             WHERE pc.MaNV = @MaNV AND pc.MaKho = @MaKho
                               AND nv.MaVaiTro IN (N'NV_KHO', N'QL_KHO') AND nv.TrangThai = 1)
                THEN 1 ELSE 0 END;
END;
GO
