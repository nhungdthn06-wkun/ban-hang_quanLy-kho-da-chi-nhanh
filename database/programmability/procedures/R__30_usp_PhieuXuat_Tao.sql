-- procedures/R__30_usp_PhieuXuat_Tao.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC11: phiếu xuất ngoài bán hàng: hủy hỏng, hao hụt, trả nhà cung cấp.
CREATE OR ALTER PROCEDURE dbo.usp_PhieuXuat_Tao
    @MaKho NVARCHAR(10), @LoaiXuat NVARCHAR(20), @MaNCC NVARCHAR(10) = NULL, @NguoiLap INT,
    @MaPhieuXuat INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.PhanCongKho WHERE MaNV = @NguoiLap AND MaKho = @MaKho)
        THROW 50009, N'BR09: Nhân viên không được phân công tại kho này.', 1;
    IF @LoaiXuat = N'TRA_NCC' AND @MaNCC IS NULL
        THROW 50011, N'Xuất trả nhà cung cấp phải có MaNCC.', 1;
    IF @LoaiXuat <> N'TRA_NCC' AND @MaNCC IS NOT NULL
        THROW 50011, N'Chỉ phiếu xuất trả nhà cung cấp (TRA_NCC) mới ghi MaNCC.', 1;
    DECLARE @TienTo NVARCHAR(10) = ISNULL((SELECT GiaTri FROM dbo.ThamSoHeThong WHERE TenThamSo = N'TIEN_TO_PHIEU_XUAT'), N'PX');
    INSERT INTO dbo.PhieuXuat (SoChungTu, MaKho, LoaiXuat, MaNCC, NguoiLap)
    VALUES (CONCAT(@TienTo, NEXT VALUE FOR dbo.seq_SoChungTu), @MaKho, @LoaiXuat, @MaNCC, @NguoiLap);
    SET @MaPhieuXuat = SCOPE_IDENTITY();
END;
GO
