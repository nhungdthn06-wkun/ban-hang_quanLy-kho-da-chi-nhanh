-- functions/R__10_00_fn_NguoiDungHienTai.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Người đang thao tác = nhân viên mà BACKEND đã xác thực rồi gắn vào phiên bằng usp_PhienLamViec_Dat.
-- Chỉ trả 1 dòng khi nhân viên và tài khoản đều còn hoạt động: khóa tài khoản là mất quyền ngay ở lần gọi sau.
-- Hàm bảng nội tuyến (inline) nên view và thủ tục dùng nó không bị chạy lặp từng dòng.
CREATE OR ALTER FUNCTION dbo.fn_NguoiDungHienTai()
RETURNS TABLE
AS
RETURN
    SELECT nv.MaNV, nv.MaVaiTro, nv.MaChiNhanh, tk.TenDangNhap
    FROM dbo.NhanVien nv
    JOIN dbo.TaiKhoan tk ON tk.MaNV = nv.MaNV
    WHERE nv.MaNV = TRY_CAST(SESSION_CONTEXT(N'MaNV') AS INT)
      AND nv.TrangThai = 1 AND tk.TrangThai = 1;
GO
