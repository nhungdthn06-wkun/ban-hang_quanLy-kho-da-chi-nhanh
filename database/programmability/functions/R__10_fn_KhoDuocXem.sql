-- functions/R__10_fn_KhoDuocXem.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR09: danh sách kho một nhân viên được xem.
--   QUAN_TRI     : mọi kho
--   QL_CHI_NHANH : mọi kho thuộc chi nhánh của mình
--   Vai trò khác : kho được phân công trong PhanCongKho
-- Hàm bảng nội tuyến (inline) nên SQL Server gộp vào kế hoạch thực thi của câu gọi, không chạy từng dòng.
CREATE OR ALTER FUNCTION dbo.fn_KhoDuocXem(@MaNV INT)
RETURNS TABLE
AS
RETURN
    SELECT k.MaKho
    FROM dbo.Kho k
    JOIN dbo.NhanVien nv ON nv.MaNV = @MaNV AND nv.TrangThai = 1
    WHERE nv.MaVaiTro = N'QUAN_TRI'
       OR (nv.MaVaiTro = N'QL_CHI_NHANH' AND k.MaChiNhanh = nv.MaChiNhanh)
       OR EXISTS (SELECT 1 FROM dbo.PhanCongKho pc WHERE pc.MaNV = nv.MaNV AND pc.MaKho = k.MaKho);
GO
