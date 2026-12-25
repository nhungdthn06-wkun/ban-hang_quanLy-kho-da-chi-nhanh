-- procedures/R__30_usp_HoaDon_ThemSanPham.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC15, BR02: đơn giá chốt theo giá hiện hành ngay lúc thêm dòng; đổi giá sau đó không ảnh hưởng hóa đơn.
-- Thêm cùng một sản phẩm lần nữa thì cộng dồn số lượng. Trigger tự tính lại TongTien (BR05).
-- Chỉ người lập hóa đơn được sửa hóa đơn nháp của mình.
CREATE OR ALTER PROCEDURE dbo.usp_HoaDon_ThemSanPham
    @MaHoaDon INT, @MaSP NVARCHAR(30), @SoLuong DECIMAL(18,3)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @Gia DECIMAL(18,2), @MaKho NVARCHAR(10), @NguoiLap INT,
            @TrangThai NVARCHAR(20), @Ton DECIMAL(18,3), @DaCo DECIMAL(18,3);
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;

    SELECT @MaKho = MaKho, @TrangThai = TrangThai, @NguoiLap = NguoiLap FROM dbo.HoaDon WHERE MaHoaDon = @MaHoaDon;
    IF @TrangThai IS NULL       THROW 50002, N'Không tìm thấy hóa đơn.', 1;
    IF @NguoiLap <> @Nguoi      THROW 50006, N'Chỉ người lập được sửa hóa đơn này.', 1;
    IF @TrangThai <> N'NHAP'    THROW 50003, N'BR07: Chỉ thêm sản phẩm khi hóa đơn ở trạng thái NHAP.', 1;
    IF @SoLuong IS NULL OR @SoLuong <= 0 THROW 50025, N'Số lượng phải lớn hơn 0.', 1;

    SELECT @Gia = gb.GiaBan FROM dbo.GiaBan gb JOIN dbo.SanPham sp ON sp.MaSP = gb.MaSP
    WHERE gb.MaSP = @MaSP AND sp.TrangThai = 1;
    IF @Gia IS NULL THROW 50014, N'Sản phẩm chưa có giá bán hoặc đã ngừng kinh doanh.', 1;

    -- Kiểm tra sớm để báo lỗi ngay trên màn hình; chốt chặn thật sự là lúc thanh toán (BR01)
    SELECT @Ton = SoLuongTon FROM dbo.TonKho WHERE MaSP = @MaSP AND MaKho = @MaKho;
    SELECT @DaCo = SoLuong FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @MaHoaDon AND MaSP = @MaSP;
    IF ISNULL(@Ton, 0) < ISNULL(@DaCo, 0) + @SoLuong
        THROW 50001, N'BR01: Số lượng vượt quá tồn kho hiện có tại kho bán.', 1;

    UPDATE dbo.ChiTietHoaDon SET SoLuong = SoLuong + @SoLuong
    WHERE MaHoaDon = @MaHoaDon AND MaSP = @MaSP;
    IF @@ROWCOUNT = 0
        INSERT INTO dbo.ChiTietHoaDon (MaHoaDon, MaSP, SoLuong, DonGiaBan)
        VALUES (@MaHoaDon, @MaSP, @SoLuong, @Gia);
END;
GO
