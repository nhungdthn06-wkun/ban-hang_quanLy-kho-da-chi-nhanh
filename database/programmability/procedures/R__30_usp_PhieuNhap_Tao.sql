-- procedures/R__30_usp_PhieuNhap_Tao.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC11: Nhân viên kho lập phiếu nhập (trạng thái NHAP). Sau đó ứng dụng INSERT các dòng ChiTietPhieuNhap.
CREATE OR ALTER PROCEDURE dbo.usp_PhieuNhap_Tao
    @MaKho NVARCHAR(10), @MaNCC NVARCHAR(10), @NguoiLap INT,
    @MaPhieuNhap INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.PhanCongKho WHERE MaNV = @NguoiLap AND MaKho = @MaKho)
        THROW 50009, N'BR09: Nhân viên không được phân công tại kho này.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.NhaCungCap WHERE MaNCC = @MaNCC AND TrangThai = 1)
        THROW 50022, N'Nhà cung cấp không tồn tại hoặc đã ngừng hợp tác.', 1;
    DECLARE @TienTo NVARCHAR(10) = ISNULL((SELECT GiaTri FROM dbo.ThamSoHeThong WHERE TenThamSo = N'TIEN_TO_PHIEU_NHAP'), N'PN');
    INSERT INTO dbo.PhieuNhap (SoChungTu, MaKho, MaNCC, NguoiLap)
    VALUES (CONCAT(@TienTo, NEXT VALUE FOR dbo.seq_SoChungTu), @MaKho, @MaNCC, @NguoiLap);
    SET @MaPhieuNhap = SCOPE_IDENTITY();
END;
GO
