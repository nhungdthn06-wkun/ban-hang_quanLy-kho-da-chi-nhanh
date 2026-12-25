-- procedures/R__30_usp_DieuChuyen_XuatHang.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC09, BR06 bước 1: NV kho / QL kho được phân công tại KHO XUẤT xuất hàng của phiếu đã duyệt.
-- Trừ tồn kho xuất (DIEU_CHUYEN_RA, BR01 không âm) và chuyển DANG_VAN_CHUYEN trong một giao dịch.
CREATE OR ALTER PROCEDURE dbo.usp_DieuChuyen_XuatHang
    @MaPhieuDC INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @KhoXuat NVARCHAR(10), @TrangThai NVARCHAR(20), @SoCT NVARCHAR(30),
            @MaSP NVARCHAR(30), @SL DECIMAL(18,3);
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @KhoXuat = MaKhoXuat, @TrangThai = TrangThai, @SoCT = SoChungTu
        FROM dbo.PhieuDieuChuyen WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuDC = @MaPhieuDC;

        IF @TrangThai IS NULL           THROW 50002, N'Không tìm thấy phiếu điều chuyển.', 1;
        IF @TrangThai <> N'DA_DUYET'    THROW 50003, N'BR07: Phiếu phải ở trạng thái đã duyệt mới được xuất hàng.', 1;
        IF dbo.fn_LaNhanVienKho(@Nguoi, @KhoXuat) = 0
            THROW 50009, N'BR09: Chỉ NV kho / QL kho được phân công tại kho xuất mới được xuất hàng.', 1;

        DECLARE c CURSOR LOCAL FAST_FORWARD FOR
            SELECT MaSP, SoLuongXuat FROM dbo.ChiTietDieuChuyen WHERE MaPhieuDC = @MaPhieuDC ORDER BY MaSP;
        OPEN c;
        FETCH NEXT FROM c INTO @MaSP, @SL;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @SL = -@SL;
            EXEC dbo.usp_BienDongTon @MaSP, @KhoXuat, @SL, N'DIEU_CHUYEN_RA', @SoCT, @Nguoi;
            FETCH NEXT FROM c INTO @MaSP, @SL;
        END;
        CLOSE c; DEALLOCATE c;

        UPDATE dbo.PhieuDieuChuyen SET TrangThai = N'DANG_VAN_CHUYEN', NgayXuat = SYSDATETIME()
        WHERE MaPhieuDC = @MaPhieuDC;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
