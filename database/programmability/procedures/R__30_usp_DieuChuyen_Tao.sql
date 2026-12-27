-- procedures/R__30_usp_DieuChuyen_Tao.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC09: NV kho / QL kho được phân công tại KHO XUẤT lập phiếu điều chuyển nháp (người lập = người của phiên).
-- Kho nhận có thể ở chi nhánh khác. Dòng sản phẩm ghi bằng usp_ChungTu_LuuChiTiet 'DC'.
CREATE OR ALTER PROCEDURE dbo.usp_DieuChuyen_Tao
    @MaKhoXuat NVARCHAR(10), @MaKhoNhan NVARCHAR(10),
    @MaPhieuDC INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai();
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF @MaKhoXuat = @MaKhoNhan
        THROW 50008, N'Kho xuất và kho nhận phải khác nhau.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Kho WHERE MaKho = @MaKhoXuat AND TrangThai = 1)
       OR NOT EXISTS (SELECT 1 FROM dbo.Kho WHERE MaKho = @MaKhoNhan AND TrangThai = 1)
        THROW 50002, N'Kho xuất hoặc kho nhận không tồn tại / đã ngừng hoạt động.', 1;
    IF dbo.fn_LaNhanVienKho(@Nguoi, @MaKhoXuat) = 0
        THROW 50009, N'BR09: Chỉ NV kho / QL kho được phân công tại kho xuất mới được lập phiếu điều chuyển.', 1;
    DECLARE @TienTo NVARCHAR(10) = ISNULL((SELECT GiaTri FROM dbo.ThamSoHeThong WHERE TenThamSo = N'TIEN_TO_PHIEU_DC'), N'DC');
    INSERT INTO dbo.PhieuDieuChuyen (SoChungTu, MaKhoXuat, MaKhoNhan, NguoiLap)
    VALUES (CONCAT(@TienTo, NEXT VALUE FOR dbo.seq_SoChungTu), @MaKhoXuat, @MaKhoNhan, @Nguoi);
    SET @MaPhieuDC = SCOPE_IDENTITY();
END;
GO
