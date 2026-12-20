-- procedures/R__30_usp_PhieuNhap_Tao.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC10: NV kho / QL kho được phân công tại kho lập phiếu nhập nháp (NHAP). Người lập = người của phiên.
-- Sau đó gọi usp_ChungTu_LuuChiTiet 'PN' để ghi dòng sản phẩm, rồi usp_PhieuNhap_GuiDuyet.
CREATE OR ALTER PROCEDURE dbo.usp_PhieuNhap_Tao
    @MaKho NVARCHAR(10), @MaNCC NVARCHAR(10),
    @MaPhieuNhap INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai();
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Kho WHERE MaKho = @MaKho AND TrangThai = 1)
        THROW 50002, N'Kho không tồn tại hoặc đã ngừng hoạt động.', 1;
    IF dbo.fn_LaNhanVienKho(@Nguoi, @MaKho) = 0
        THROW 50009, N'BR09: Chỉ NV kho / QL kho được phân công tại kho này mới được lập phiếu nhập.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.NhaCungCap WHERE MaNCC = @MaNCC AND TrangThai = 1)
        THROW 50022, N'Nhà cung cấp không tồn tại hoặc đã ngừng hợp tác.', 1;
    DECLARE @TienTo NVARCHAR(10) = ISNULL((SELECT GiaTri FROM dbo.ThamSoHeThong WHERE TenThamSo = N'TIEN_TO_PHIEU_NHAP'), N'PN');
    INSERT INTO dbo.PhieuNhap (SoChungTu, MaKho, MaNCC, NguoiLap)
    VALUES (CONCAT(@TienTo, NEXT VALUE FOR dbo.seq_SoChungTu), @MaKho, @MaNCC, @Nguoi);
    SET @MaPhieuNhap = SCOPE_IDENTITY();
END;
GO
