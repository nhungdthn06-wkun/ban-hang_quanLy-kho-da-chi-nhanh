-- procedures/R__30_usp_KiemKe_GuiDuyet.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC13: người lập gửi phiếu kiểm kê sang CHO_DUYET khi mọi dòng đã có số thực tế.
CREATE OR ALTER PROCEDURE dbo.usp_KiemKe_GuiDuyet
    @MaPhieuKK INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @NguoiLap INT, @TrangThai NVARCHAR(20);
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    SELECT @NguoiLap = NguoiLap, @TrangThai = TrangThai FROM dbo.PhieuKiemKe WHERE MaPhieuKK = @MaPhieuKK;
    IF @TrangThai IS NULL               THROW 50002, N'Không tìm thấy phiếu kiểm kê.', 1;
    IF @TrangThai <> N'DANG_KIEM_KE'    THROW 50003, N'BR07: Chỉ gửi duyệt được phiếu kiểm kê đang kiểm kê.', 1;
    IF @NguoiLap <> @Nguoi              THROW 50006, N'Chỉ người lập được gửi duyệt phiếu này.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ChiTietKiemKe WHERE MaPhieuKK = @MaPhieuKK AND SoLuongThucTe IS NULL)
        THROW 50013, N'Còn sản phẩm chưa nhập số lượng thực tế.', 1;
    UPDATE dbo.PhieuKiemKe SET TrangThai = N'CHO_DUYET' WHERE MaPhieuKK = @MaPhieuKK;
END;
GO
