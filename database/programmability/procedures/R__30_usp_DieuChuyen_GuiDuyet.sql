-- procedures/R__30_usp_DieuChuyen_GuiDuyet.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC09: người lập gửi phiếu điều chuyển NHAP sang CHO_DUYET (chờ QL kho của kho xuất).
CREATE OR ALTER PROCEDURE dbo.usp_DieuChuyen_GuiDuyet
    @MaPhieuDC INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @NguoiLap INT, @TrangThai NVARCHAR(20);
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    SELECT @NguoiLap = NguoiLap, @TrangThai = TrangThai FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @MaPhieuDC;
    IF @TrangThai IS NULL        THROW 50002, N'Không tìm thấy phiếu điều chuyển.', 1;
    IF @TrangThai <> N'NHAP'     THROW 50003, N'BR07: Chỉ gửi duyệt được phiếu điều chuyển đang ở trạng thái NHAP.', 1;
    IF @NguoiLap <> @Nguoi       THROW 50006, N'Chỉ người lập được gửi duyệt phiếu này.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.ChiTietDieuChuyen WHERE MaPhieuDC = @MaPhieuDC)
        THROW 50010, N'Phiếu điều chuyển chưa có dòng sản phẩm.', 1;
    UPDATE dbo.PhieuDieuChuyen SET TrangThai = N'CHO_DUYET' WHERE MaPhieuDC = @MaPhieuDC;
END;
GO
