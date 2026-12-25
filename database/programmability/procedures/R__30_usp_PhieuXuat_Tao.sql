-- procedures/R__30_usp_PhieuXuat_Tao.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC10: NV kho / QL kho được phân công lập phiếu xuất khác (HUY_HONG, HAO_HUT, TRA_NCC).
-- Chỉ TRA_NCC mới ghi MaNCC (khớp CK_PhieuXuat_NCC).
CREATE OR ALTER PROCEDURE dbo.usp_PhieuXuat_Tao
    @MaKho NVARCHAR(10), @LoaiXuat NVARCHAR(20), @MaNCC NVARCHAR(10) = NULL,
    @MaPhieuXuat INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai();
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Kho WHERE MaKho = @MaKho AND TrangThai = 1)
        THROW 50002, N'Kho không tồn tại hoặc đã ngừng hoạt động.', 1;
    IF dbo.fn_LaNhanVienKho(@Nguoi, @MaKho) = 0
        THROW 50009, N'BR09: Chỉ NV kho / QL kho được phân công tại kho này mới được lập phiếu xuất.', 1;
    IF @LoaiXuat IS NULL OR @LoaiXuat NOT IN (N'HUY_HONG', N'HAO_HUT', N'TRA_NCC')
        THROW 50011, N'Loại xuất phải là HUY_HONG, HAO_HUT hoặc TRA_NCC.', 1;
    IF @LoaiXuat = N'TRA_NCC' AND NOT EXISTS (SELECT 1 FROM dbo.NhaCungCap WHERE MaNCC = @MaNCC)
        THROW 50011, N'Xuất trả nhà cung cấp phải có MaNCC hợp lệ.', 1;
    IF @LoaiXuat <> N'TRA_NCC' AND @MaNCC IS NOT NULL
        THROW 50011, N'Chỉ phiếu xuất trả nhà cung cấp (TRA_NCC) mới ghi MaNCC.', 1;
    DECLARE @TienTo NVARCHAR(10) = ISNULL((SELECT GiaTri FROM dbo.ThamSoHeThong WHERE TenThamSo = N'TIEN_TO_PHIEU_XUAT'), N'PX');
    INSERT INTO dbo.PhieuXuat (SoChungTu, MaKho, LoaiXuat, MaNCC, NguoiLap)
    VALUES (CONCAT(@TienTo, NEXT VALUE FOR dbo.seq_SoChungTu), @MaKho, @LoaiXuat, @MaNCC, @Nguoi);
    SET @MaPhieuXuat = SCOPE_IDENTITY();
END;
GO
