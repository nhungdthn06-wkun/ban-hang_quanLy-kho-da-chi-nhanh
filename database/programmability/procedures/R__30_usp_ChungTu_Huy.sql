-- procedures/R__30_usp_ChungTu_Huy.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Hủy chứng từ chưa ảnh hưởng tồn kho: phiếu nhập / phiếu xuất ở NHAP hoặc CHO_DUYET,
-- phiếu điều chuyển ở NHAP, CHO_DUYET hoặc DA_DUYET (chưa xuất hàng). Trigger ghi nhật ký HUY.
-- @Loai: PN | PX | DC
CREATE OR ALTER PROCEDURE dbo.usp_ChungTu_Huy
    @Loai          NVARCHAR(2),
    @MaChungTu     INT,
    @NguoiThucHien INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @MaKho NVARCHAR(10), @NguoiLap INT, @TrangThai NVARCHAR(20);

    IF @Loai = N'PN'
        SELECT @MaKho = MaKho, @NguoiLap = NguoiLap, @TrangThai = TrangThai FROM dbo.PhieuNhap WHERE MaPhieuNhap = @MaChungTu;
    ELSE IF @Loai = N'PX'
        SELECT @MaKho = MaKho, @NguoiLap = NguoiLap, @TrangThai = TrangThai FROM dbo.PhieuXuat WHERE MaPhieuXuat = @MaChungTu;
    ELSE IF @Loai = N'DC'
        SELECT @MaKho = MaKhoXuat, @NguoiLap = NguoiLap, @TrangThai = TrangThai FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @MaChungTu;
    ELSE
        THROW 50023, N'Loại chứng từ phải là PN, PX hoặc DC.', 1;

    IF @TrangThai IS NULL THROW 50002, N'Không tìm thấy chứng từ.', 1;
    -- Người lập hoặc quản lý kho / quản lý chi nhánh của kho đó mới được hủy
    IF @NguoiThucHien <> @NguoiLap
       AND dbo.fn_LaQuanLyKho(@NguoiThucHien, @MaKho) = 0
       AND dbo.fn_LaQuanLyChiNhanhCuaKho(@NguoiThucHien, @MaKho) = 0
        THROW 50005, N'BR09: Không có quyền hủy chứng từ này.', 1;

    EXEC sys.sp_set_session_context @key = N'MaNV', @value = @NguoiThucHien;  -- để nhật ký ghi đúng người hủy
    IF @Loai = N'PN'      UPDATE dbo.PhieuNhap       SET TrangThai = N'HUY' WHERE MaPhieuNhap = @MaChungTu;
    ELSE IF @Loai = N'PX' UPDATE dbo.PhieuXuat       SET TrangThai = N'HUY' WHERE MaPhieuXuat = @MaChungTu;
    ELSE                  UPDATE dbo.PhieuDieuChuyen SET TrangThai = N'HUY' WHERE MaPhieuDC = @MaChungTu;
END;
GO
