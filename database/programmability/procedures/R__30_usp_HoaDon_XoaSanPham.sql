-- procedures/R__30_usp_HoaDon_XoaSanPham.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC15: người lập bỏ một dòng khỏi hóa đơn nháp (trigger chặn nếu hóa đơn đã thanh toán).
CREATE OR ALTER PROCEDURE dbo.usp_HoaDon_XoaSanPham
    @MaHoaDon INT, @MaSP NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @NguoiLap INT;
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    SELECT @NguoiLap = NguoiLap FROM dbo.HoaDon WHERE MaHoaDon = @MaHoaDon;
    IF @NguoiLap IS NULL   THROW 50002, N'Không tìm thấy hóa đơn.', 1;
    IF @NguoiLap <> @Nguoi THROW 50006, N'Chỉ người lập được sửa hóa đơn này.', 1;
    DELETE FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @MaHoaDon AND MaSP = @MaSP;
END;
GO
