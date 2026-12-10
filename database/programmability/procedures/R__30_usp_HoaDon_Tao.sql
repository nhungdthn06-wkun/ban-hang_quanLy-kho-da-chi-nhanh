-- procedures/R__30_usp_HoaDon_Tao.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC15: Nhân viên bán hàng tạo hóa đơn nháp tại kho được phân công (BR09).
CREATE OR ALTER PROCEDURE dbo.usp_HoaDon_Tao
    @MaKho NVARCHAR(10), @MaKH INT, @NguoiLap INT,
    @MaHoaDon INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.PhanCongKho pc JOIN dbo.NhanVien nv ON nv.MaNV = pc.MaNV
                   WHERE pc.MaNV = @NguoiLap AND pc.MaKho = @MaKho
                     AND nv.MaVaiTro = N'NV_BAN_HANG' AND nv.TrangThai = 1)
        THROW 50009, N'BR09: Nhân viên bán hàng không được phân công tại kho này.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.KhachHang WHERE MaKH = @MaKH AND TrangThai = 1)
        THROW 50024, N'Khách hàng không tồn tại hoặc đã ngừng hoạt động.', 1;
    DECLARE @TienTo NVARCHAR(10) = ISNULL((SELECT GiaTri FROM dbo.ThamSoHeThong WHERE TenThamSo = N'TIEN_TO_HOA_DON'), N'HD');
    INSERT INTO dbo.HoaDon (SoHoaDon, MaKho, MaKH, NguoiLap)
    VALUES (CONCAT(@TienTo, NEXT VALUE FOR dbo.seq_SoChungTu), @MaKho, @MaKH, @NguoiLap);
    SET @MaHoaDon = SCOPE_IDENTITY();
END;
GO
