-- procedures/R__30_usp_ChungTu_Huy.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC10, UC09: hủy phiếu nhập / phiếu xuất (NHAP hoặc CHO_DUYET) và phiếu điều chuyển chưa xuất hàng
-- (NHAP, CHO_DUYET, DA_DUYET). Trigger kiểm tra chuyển trạng thái và ghi nhật ký HUY đúng người hủy.
-- Quyền: người lập, hoặc Quản lý kho của kho (phiếu điều chuyển: kho xuất). QL chi nhánh không hủy thay.
-- @Loai: PN | PX | DC
CREATE OR ALTER PROCEDURE dbo.usp_ChungTu_Huy
    @Loai      NVARCHAR(2),
    @MaChungTu INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @MaKho NVARCHAR(10), @NguoiLap INT, @TrangThai NVARCHAR(20);
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF @Loai IS NULL OR @Loai NOT IN (N'PN', N'PX', N'DC')
        THROW 50023, N'Loại chứng từ phải là PN, PX hoặc DC.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        IF @Loai = N'PN'
            SELECT @MaKho = MaKho, @NguoiLap = NguoiLap, @TrangThai = TrangThai
            FROM dbo.PhieuNhap WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuNhap = @MaChungTu;
        ELSE IF @Loai = N'PX'
            SELECT @MaKho = MaKho, @NguoiLap = NguoiLap, @TrangThai = TrangThai
            FROM dbo.PhieuXuat WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuXuat = @MaChungTu;
        ELSE
            SELECT @MaKho = MaKhoXuat, @NguoiLap = NguoiLap, @TrangThai = TrangThai
            FROM dbo.PhieuDieuChuyen WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuDC = @MaChungTu;

        IF @TrangThai IS NULL THROW 50002, N'Không tìm thấy chứng từ.', 1;
        IF @Nguoi <> @NguoiLap AND dbo.fn_LaQuanLyKho(@Nguoi, @MaKho) = 0
            THROW 50005, N'BR09: Chỉ người lập hoặc Quản lý kho của kho được hủy chứng từ này.', 1;
        IF @TrangThai NOT IN (N'NHAP', N'CHO_DUYET') AND NOT (@Loai = N'DC' AND @TrangThai = N'DA_DUYET')
            THROW 50003, N'BR07: Chứng từ đã chốt hoặc đã xuất hàng, không hủy được.', 1;

        IF @Loai = N'PN'      UPDATE dbo.PhieuNhap       SET TrangThai = N'HUY' WHERE MaPhieuNhap = @MaChungTu;
        ELSE IF @Loai = N'PX' UPDATE dbo.PhieuXuat       SET TrangThai = N'HUY' WHERE MaPhieuXuat = @MaChungTu;
        ELSE                  UPDATE dbo.PhieuDieuChuyen SET TrangThai = N'HUY' WHERE MaPhieuDC = @MaChungTu;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
