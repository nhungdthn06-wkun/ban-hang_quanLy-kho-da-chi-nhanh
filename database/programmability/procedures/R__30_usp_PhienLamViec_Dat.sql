-- procedures/R__30_usp_PhienLamViec_Dat.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC01: BƯỚC 2. Gắn người dùng ĐÃ ĐƯỢC BACKEND XÁC THỰC vào kết nối hiện tại.
--   * Tham số là TenDangNhap lấy từ principal của Spring Security (phiên / JWT đã kiểm chữ ký),
--     KHÔNG lấy từ body / query do giao diện gửi lên. Giao diện không bao giờ truyền MaNV.
--   * Backend gọi thủ tục này ở ĐẦU MỖI request trên kết nối mượn từ pool (kết nối được dùng lại),
--     và gọi với @TenDangNhap = NULL khi trả kết nối để xóa danh tính.
--   * Mọi thủ tục nghiệp vụ, trigger nhật ký và view phạm vi đọc người thao tác từ đây
--     (dbo.fn_MaNVHienTai / dbo.fn_NguoiDungHienTai), nên không tham số nào khác quyết định danh tính.
-- Tài khoản hoặc nhân viên bị khóa: báo lỗi 50020 và xóa danh tính cũ trên kết nối.
CREATE OR ALTER PROCEDURE dbo.usp_PhienLamViec_Dat
    @TenDangNhap NVARCHAR(50),
    @MaNV        INT          = NULL OUTPUT,
    @MaVaiTro    NVARCHAR(30) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT @MaNV = NULL, @MaVaiTro = NULL;
    EXEC sys.sp_set_session_context @key = N'MaNV', @value = NULL;
    IF @TenDangNhap IS NULL RETURN;

    SELECT @MaNV = nv.MaNV, @MaVaiTro = nv.MaVaiTro
    FROM dbo.TaiKhoan tk
    JOIN dbo.NhanVien nv ON nv.MaNV = tk.MaNV
    WHERE tk.TenDangNhap = @TenDangNhap AND tk.TrangThai = 1 AND nv.TrangThai = 1;

    IF @MaNV IS NULL
        THROW 50020, N'Tài khoản không tồn tại hoặc đã bị khóa.', 1;
    EXEC sys.sp_set_session_context @key = N'MaNV', @value = @MaNV;
END;
GO
