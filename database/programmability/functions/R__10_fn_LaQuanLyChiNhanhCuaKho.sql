-- functions/R__10_fn_LaQuanLyChiNhanhCuaKho.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- 1 nếu @MaNV là Quản lý chi nhánh (đang hoạt động) của chi nhánh sở hữu kho @MaKho.
CREATE OR ALTER FUNCTION dbo.fn_LaQuanLyChiNhanhCuaKho(@MaNV INT, @MaKho NVARCHAR(10))
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1
                             FROM dbo.NhanVien nv
                             JOIN dbo.Kho k ON k.MaChiNhanh = nv.MaChiNhanh
                             WHERE nv.MaNV = @MaNV AND k.MaKho = @MaKho
                               AND nv.MaVaiTro = N'QL_CHI_NHANH' AND nv.TrangThai = 1)
                THEN 1 ELSE 0 END;
END;
GO
