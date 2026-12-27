-- procedures/R__30_usp_HoaDon_Tao.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC15: NV bán hàng được phân công tại kho tạo hóa đơn nháp (người lập = người của phiên).
CREATE OR ALTER PROCEDURE dbo.usp_HoaDon_Tao
    @MaKho NVARCHAR(10), @MaKH INT,
    @MaHoaDon INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai();
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF dbo.fn_LaNhanVienBanHang(@Nguoi, @MaKho) = 0
        THROW 50009, N'BR09: Chỉ NV bán hàng được phân công tại kho này mới được lập hóa đơn.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.KhachHang WHERE MaKH = @MaKH AND TrangThai = 1)
        THROW 50024, N'Khách hàng không tồn tại hoặc đã ngừng hoạt động.', 1;
    DECLARE @TienTo NVARCHAR(10) = ISNULL((SELECT GiaTri FROM dbo.ThamSoHeThong WHERE TenThamSo = N'TIEN_TO_HOA_DON'), N'HD');
    INSERT INTO dbo.HoaDon (SoHoaDon, MaKho, MaKH, NguoiLap)
    VALUES (CONCAT(@TienTo, NEXT VALUE FOR dbo.seq_SoChungTu), @MaKho, @MaKH, @Nguoi);
    SET @MaHoaDon = SCOPE_IDENTITY();
END;
GO
