-- procedures/R__30_usp_ChungTu_LuuChiTiet.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Ghi dòng sản phẩm cho chứng từ kho. Ứng dụng KHÔNG ghi thẳng vào bảng chi tiết.
--   PN (phiếu nhập, NHAP)        : [{"MaSP":"SP001","SoLuong":10,"DonGiaNhap":6643000}]   -> thay toàn bộ dòng
--   PX (phiếu xuất, NHAP)        : [{"MaSP":"SP001","SoLuong":2}]                         -> thay toàn bộ dòng
--   DC (phiếu điều chuyển, NHAP) : [{"MaSP":"SP001","SoLuong":5}]  (số lượng xuất)        -> thay toàn bộ dòng
--   KK (phiếu kiểm kê, DANG_KIEM_KE): [{"MaSP":"SP001","SoLuongThucTe":24}]               -> ghi số đếm thực tế
-- Quyền: PN/PX/DC chỉ NGƯỜI LẬP (vẫn còn là NV kho / QL kho của kho); KK là NV kho / QL kho của kho kiểm.
CREATE OR ALTER PROCEDURE dbo.usp_ChungTu_LuuChiTiet
    @Loai        NVARCHAR(2),
    @MaChungTu   INT,
    @ChiTietJson NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Nguoi INT = dbo.fn_MaNVHienTai(), @MaKho NVARCHAR(10), @NguoiLap INT, @TrangThai NVARCHAR(20);
    DECLARE @Dong TABLE (MaSP NVARCHAR(30), SoLuong DECIMAL(18,3), DonGiaNhap DECIMAL(18,2), SoLuongThucTe DECIMAL(18,3));
    IF @Nguoi IS NULL THROW 50030, N'Phiên chưa xác thực: backend phải gọi usp_PhienLamViec_Dat trước.', 1;
    IF @Loai IS NULL OR @Loai NOT IN (N'PN', N'PX', N'DC', N'KK')
        THROW 50023, N'Loại chứng từ phải là PN, PX, DC hoặc KK.', 1;
    IF ISJSON(@ChiTietJson) <> 1 OR LEFT(LTRIM(@ChiTietJson), 1) <> N'['
        THROW 50031, N'Chi tiết phải là mảng JSON hợp lệ.', 1;

    INSERT INTO @Dong (MaSP, SoLuong, DonGiaNhap, SoLuongThucTe)
    SELECT MaSP, SoLuong, DonGiaNhap, SoLuongThucTe
    FROM OPENJSON(@ChiTietJson)
         WITH (MaSP NVARCHAR(30), SoLuong DECIMAL(18,3), DonGiaNhap DECIMAL(18,2), SoLuongThucTe DECIMAL(18,3));

    IF EXISTS (SELECT 1 FROM @Dong WHERE MaSP IS NULL)
        THROW 50031, N'Mỗi dòng phải có MaSP.', 1;
    IF EXISTS (SELECT MaSP FROM @Dong GROUP BY MaSP HAVING COUNT(*) > 1)
        THROW 50031, N'Một sản phẩm chỉ được xuất hiện một lần trong chi tiết.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        IF @Loai = N'PN'
            SELECT @MaKho = MaKho, @NguoiLap = NguoiLap, @TrangThai = TrangThai
            FROM dbo.PhieuNhap WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuNhap = @MaChungTu;
        ELSE IF @Loai = N'PX'
            SELECT @MaKho = MaKho, @NguoiLap = NguoiLap, @TrangThai = TrangThai
            FROM dbo.PhieuXuat WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuXuat = @MaChungTu;
        ELSE IF @Loai = N'DC'
            SELECT @MaKho = MaKhoXuat, @NguoiLap = NguoiLap, @TrangThai = TrangThai
            FROM dbo.PhieuDieuChuyen WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuDC = @MaChungTu;
        ELSE
            SELECT @MaKho = MaKho, @NguoiLap = NguoiLap, @TrangThai = TrangThai
            FROM dbo.PhieuKiemKe WITH (UPDLOCK, ROWLOCK) WHERE MaPhieuKK = @MaChungTu;

        IF @TrangThai IS NULL THROW 50002, N'Không tìm thấy chứng từ.', 1;
        IF dbo.fn_LaNhanVienKho(@Nguoi, @MaKho) = 0
            THROW 50009, N'BR09: Chỉ NV kho / QL kho được phân công tại kho này mới được ghi chi tiết.', 1;

        IF @Loai = N'KK'
        BEGIN
            IF @TrangThai <> N'DANG_KIEM_KE'
                THROW 50003, N'BR07: Chỉ ghi số thực tế khi phiếu kiểm kê đang kiểm kê.', 1;
            IF EXISTS (SELECT 1 FROM @Dong WHERE SoLuongThucTe IS NULL OR SoLuongThucTe < 0)
                THROW 50025, N'Số lượng thực tế phải lớn hơn hoặc bằng 0.', 1;
            IF EXISTS (SELECT 1 FROM @Dong d WHERE NOT EXISTS
                       (SELECT 1 FROM dbo.ChiTietKiemKe ct WHERE ct.MaPhieuKK = @MaChungTu AND ct.MaSP = d.MaSP))
                THROW 50031, N'Có sản phẩm không nằm trong phiếu kiểm kê.', 1;
            UPDATE ct SET SoLuongThucTe = d.SoLuongThucTe
            FROM dbo.ChiTietKiemKe ct JOIN @Dong d ON d.MaSP = ct.MaSP
            WHERE ct.MaPhieuKK = @MaChungTu;
        END
        ELSE
        BEGIN
            IF @TrangThai <> N'NHAP'
                THROW 50003, N'BR07: Chỉ sửa chi tiết khi chứng từ còn ở trạng thái NHAP.', 1;
            IF @NguoiLap <> @Nguoi
                THROW 50006, N'Chỉ người lập được sửa chi tiết chứng từ nháp.', 1;
            IF NOT EXISTS (SELECT 1 FROM @Dong)
                THROW 50010, N'Chứng từ phải có ít nhất một dòng sản phẩm.', 1;
            IF EXISTS (SELECT 1 FROM @Dong d WHERE NOT EXISTS
                       (SELECT 1 FROM dbo.SanPham sp WHERE sp.MaSP = d.MaSP AND sp.TrangThai = 1))
                THROW 50032, N'Có sản phẩm không tồn tại hoặc đã ngừng kinh doanh.', 1;
            IF EXISTS (SELECT 1 FROM @Dong WHERE SoLuong IS NULL OR SoLuong <= 0)
                THROW 50025, N'Số lượng phải lớn hơn 0.', 1;
            IF @Loai = N'PN' AND EXISTS (SELECT 1 FROM @Dong WHERE DonGiaNhap IS NULL OR DonGiaNhap <= 0)
                THROW 50021, N'Đơn giá nhập phải lớn hơn 0.', 1;

            IF @Loai = N'PN'
            BEGIN
                DELETE FROM dbo.ChiTietPhieuNhap WHERE MaPhieuNhap = @MaChungTu;
                INSERT INTO dbo.ChiTietPhieuNhap (MaPhieuNhap, MaSP, SoLuong, DonGiaNhap)
                SELECT @MaChungTu, MaSP, SoLuong, DonGiaNhap FROM @Dong;
            END
            ELSE IF @Loai = N'PX'
            BEGIN
                DELETE FROM dbo.ChiTietPhieuXuat WHERE MaPhieuXuat = @MaChungTu;
                INSERT INTO dbo.ChiTietPhieuXuat (MaPhieuXuat, MaSP, SoLuong)
                SELECT @MaChungTu, MaSP, SoLuong FROM @Dong;
            END
            ELSE
            BEGIN
                DELETE FROM dbo.ChiTietDieuChuyen WHERE MaPhieuDC = @MaChungTu;
                INSERT INTO dbo.ChiTietDieuChuyen (MaPhieuDC, MaSP, SoLuongXuat)
                SELECT @MaChungTu, MaSP, SoLuong FROM @Dong;
            END;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
