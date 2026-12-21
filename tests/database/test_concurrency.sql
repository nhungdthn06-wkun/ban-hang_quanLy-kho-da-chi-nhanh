-- ============================================================================
-- tests/database/test_concurrency.sql  |  DT02 - Hai phiên cùng bán món hàng cuối cùng (BR01)  |  Lê Trung Phúc
--
-- Mục tiêu: chứng minh SoLuongTon KHÔNG BAO GIỜ âm khi hai phiên làm việc cùng thanh toán sản phẩm chỉ còn 1 cái.
-- Dùng dữ liệu seed của nhóm: SP_DEMO tại KHO01 (seed để tồn đúng 1), NV bán hàng bh01.nv, NV kho kho01.nv,
-- QL kho kho01.ql. Mọi thao tác chạy bằng user dt02_app + phiên làm việc (usp_PhienLamViec_Dat), đúng như ứng dụng.
--
-- CÁCH 1 - hai cửa sổ dòng lệnh (khuyên dùng, tự động chấm DAT/SAI):
--   sqlcmd -S localhost -E -C -I -f 65001 -b -d DT02 -i tests\database\test_concurrency.sql -v PHAN=0
--   (cửa sổ 1) sqlcmd -S localhost -E -C -I -f 65001 -b -d DT02 -i tests\database\test_concurrency.sql -v PHAN=A
--   (cửa sổ 2, trong vòng 15 giây) sqlcmd ... -i tests\database\test_concurrency.sql -v PHAN=B
--   PHẦN B in bảng kết quả và trả mã thoát khác 0 nếu SAI.
-- CÁCH 2 - SSMS / VS Code (không bật SQLCMD mode): mở file ở HAI tab cùng kết nối DT02.
--   Tab A: bôi đen PHẦN 0 rồi chạy; bôi đen PHẦN A rồi chạy (A giữ giao dịch 15 giây).
--   Trong 15 giây đó, tab B: bôi đen PHẦN B rồi chạy. B "treo" chờ khóa của A, rồi nhận lỗi 50001.
-- PHẦN A và PHẦN B tự tìm 2 hóa đơn SP_DEMO mới nhất của bh01.nv tại KHO01 (do PHẦN 0 tạo),
-- nên không cần bảng tạm dùng chung giữa hai phiên.
-- ============================================================================

-- ======================================================================== PHẦN 0: chuẩn bị
IF N'$(PHAN)' NOT LIKE N'$%' AND N'$(PHAN)' <> N'0' RETURN;   -- chạy bằng sqlcmd: chỉ chạy khi PHAN=0
SET NOCOUNT ON;
DECLARE @Kho NVARCHAR(10) = N'KHO01', @SP NVARCHAR(30) = N'SP_DEMO', @Ton DECIMAL(18,3), @Ma INT, @Cu INT,
        @KH INT = (SELECT MIN(MaKH) FROM dbo.KhachHang WHERE HoTen = N'Khách lẻ'),
        @BanHang INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'bh01.nv'),
        @Json NVARCHAR(200);

-- (đọc bằng quyền DBA để chuẩn bị; mọi thao tác ghi bên dưới đều qua dt02_app)
-- 0.1 Bỏ các hóa đơn nháp demo của lần chạy trước
WHILE 1 = 1
BEGIN
    SET @Cu = (SELECT TOP (1) h.MaHoaDon FROM dbo.HoaDon h
               WHERE h.TrangThai = N'NHAP' AND h.NguoiLap = @BanHang AND h.MaKho = @Kho
                 AND EXISTS (SELECT 1 FROM dbo.ChiTietHoaDon c WHERE c.MaHoaDon = h.MaHoaDon AND c.MaSP = @SP));
    IF @Cu IS NULL BREAK;
    EXECUTE AS USER = N'dt02_app';
        EXEC dbo.usp_PhienLamViec_Dat N'bh01.nv';
        EXEC dbo.usp_HoaDon_XoaNhap @Cu;
        EXEC dbo.usp_PhienLamViec_Dat NULL;
    REVERT;
END;

-- 0.2 Đưa tồn về đúng 1 bằng chứng từ thật (nhập hoặc xuất hao hụt) để sổ tồn kho vẫn khớp
SET @Ton = ISNULL((SELECT SoLuongTon FROM dbo.TonKho WHERE MaSP = @SP AND MaKho = @Kho), 0);
IF @Ton <> 1
BEGIN
    EXECUTE AS USER = N'dt02_app';
        EXEC dbo.usp_PhienLamViec_Dat N'kho01.nv';
        IF @Ton < 1
        BEGIN
            SET @Json = CONCAT(N'[{"MaSP":"', @SP, N'","SoLuong":', 1 - @Ton, N',"DonGiaNhap":80000}]');
            EXEC dbo.usp_PhieuNhap_Tao @Kho, N'NCC01', @Ma OUTPUT;
            EXEC dbo.usp_ChungTu_LuuChiTiet N'PN', @Ma, @Json;
            EXEC dbo.usp_PhieuNhap_GuiDuyet @Ma;
            EXEC dbo.usp_PhienLamViec_Dat N'kho01.ql';
            EXEC dbo.usp_PhieuNhap_Duyet @Ma, 1;
        END
        ELSE
        BEGIN
            SET @Json = CONCAT(N'[{"MaSP":"', @SP, N'","SoLuong":', @Ton - 1, N'}]');
            EXEC dbo.usp_PhieuXuat_Tao @Kho, N'HAO_HUT', NULL, @Ma OUTPUT;
            EXEC dbo.usp_ChungTu_LuuChiTiet N'PX', @Ma, @Json;
            EXEC dbo.usp_PhieuXuat_GuiDuyet @Ma;
            EXEC dbo.usp_PhienLamViec_Dat N'kho01.ql';
            EXEC dbo.usp_PhieuXuat_Duyet @Ma, 1;
        END;
        EXEC dbo.usp_PhienLamViec_Dat NULL;
    REVERT;
END;

-- 0.3 Hai hóa đơn nháp của bh01.nv, mỗi hóa đơn mua 1 cái SP_DEMO
EXECUTE AS USER = N'dt02_app';
    EXEC dbo.usp_PhienLamViec_Dat N'bh01.nv';
    EXEC dbo.usp_HoaDon_Tao @Kho, @KH, @Ma OUTPUT;
    EXEC dbo.usp_HoaDon_ThemSanPham @Ma, @SP, 1;
    EXEC dbo.usp_HoaDon_Tao @Kho, @KH, @Ma OUTPUT;
    EXEC dbo.usp_HoaDon_ThemSanPham @Ma, @SP, 1;
    EXEC dbo.usp_PhienLamViec_Dat NULL;
REVERT;

SELECT h.MaHoaDon, h.SoHoaDon, h.TrangThai, t.SoLuongTon AS TonHienTai_PhaiBang1
FROM dbo.HoaDon h JOIN dbo.TonKho t ON t.MaKho = h.MaKho AND t.MaSP = @SP
WHERE h.TrangThai = N'NHAP' AND h.NguoiLap = @BanHang AND h.MaKho = @Kho
  AND EXISTS (SELECT 1 FROM dbo.ChiTietHoaDon c WHERE c.MaHoaDon = h.MaHoaDon AND c.MaSP = @SP);
IF (SELECT SoLuongTon FROM dbo.TonKho WHERE MaSP = @SP AND MaKho = @Kho) <> 1
    THROW 59001, N'Chuẩn bị thất bại: tồn SP_DEMO tại KHO01 không bằng 1.', 1;
PRINT N'PHẦN 0 xong: tồn SP_DEMO tại KHO01 = 1, có 2 hóa đơn nháp.';
GO

-- ======================================================================== PHẦN A: phiên A thanh toán hóa đơn thứ nhất, giữ khóa 15 giây
IF N'$(PHAN)' NOT LIKE N'$%' AND N'$(PHAN)' <> N'A' RETURN;
SET NOCOUNT ON;
DECLARE @BanHang INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'bh01.nv');
DECLARE @A INT = (SELECT MIN(h.MaHoaDon) FROM dbo.HoaDon h
                  WHERE h.TrangThai = N'NHAP' AND h.NguoiLap = @BanHang AND h.MaKho = N'KHO01'
                    AND EXISTS (SELECT 1 FROM dbo.ChiTietHoaDon c WHERE c.MaHoaDon = h.MaHoaDon AND c.MaSP = N'SP_DEMO'));
EXECUTE AS USER = N'dt02_app';
EXEC dbo.usp_PhienLamViec_Dat N'bh01.nv';
BEGIN TRANSACTION;
    EXEC dbo.usp_HoaDon_ThanhToan @MaHoaDon = @A, @HinhThucThanhToan = N'TIEN_MAT';
    RAISERROR(N'A đã trừ tồn và đang giữ khóa dòng TonKho 15 giây: chạy PHẦN B ngay bây giờ...', 0, 1) WITH NOWAIT;
    WAITFOR DELAY '00:00:15';
COMMIT;
EXEC dbo.usp_PhienLamViec_Dat NULL;
REVERT;
PRINT CONCAT(N'A: COMMIT xong hóa đơn ', @A, N'.');
GO

-- ======================================================================== PHẦN B: phiên B thanh toán hóa đơn thứ hai (chạy khi A còn giữ khóa)
IF N'$(PHAN)' NOT LIKE N'$%' AND N'$(PHAN)' <> N'B' RETURN;
SET NOCOUNT ON;
DECLARE @BanHang INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'bh01.nv'),
        @SoLoi INT, @Loi NVARCHAR(400), @BatDau DATETIME2 = SYSDATETIME(), @ChoMs INT;
-- Hai hóa đơn PHẦN 0 tạo = 2 hóa đơn SP_DEMO mới nhất của bh01.nv tại KHO01
DECLARE @HD TABLE (STT INT, MaHoaDon INT);
INSERT INTO @HD
SELECT TOP (2) ROW_NUMBER() OVER (ORDER BY h.MaHoaDon), h.MaHoaDon
FROM dbo.HoaDon h
WHERE h.NguoiLap = @BanHang AND h.MaKho = N'KHO01'
  AND EXISTS (SELECT 1 FROM dbo.ChiTietHoaDon c WHERE c.MaHoaDon = h.MaHoaDon AND c.MaSP = N'SP_DEMO')
ORDER BY h.MaHoaDon DESC;
DECLARE @A INT = (SELECT MaHoaDon FROM @HD WHERE STT = 1), @B INT = (SELECT MaHoaDon FROM @HD WHERE STT = 2);

EXECUTE AS USER = N'dt02_app';
EXEC dbo.usp_PhienLamViec_Dat N'bh01.nv';
BEGIN TRY
    EXEC dbo.usp_HoaDon_ThanhToan @MaHoaDon = @B, @HinhThucThanhToan = N'TIEN_MAT';   -- sẽ chờ khóa của A
END TRY
BEGIN CATCH
    SELECT @SoLoi = ERROR_NUMBER(), @Loi = ERROR_MESSAGE();
END CATCH;
EXEC dbo.usp_PhienLamViec_Dat NULL;
REVERT;
SET @ChoMs = DATEDIFF(MILLISECOND, @BatDau, SYSDATETIME());

DECLARE @TTA NVARCHAR(20) = (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @A),
        @TTB NVARCHAR(20) = (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @B),
        @Ton DECIMAL(18,3) = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaSP = N'SP_DEMO' AND MaKho = N'KHO01'),
        @Lech INT = (SELECT COUNT(*) FROM dbo.vw_KiemTraNhatQuanTon WHERE MaSP = N'SP_DEMO'),
        @Am INT = (SELECT COUNT(*) FROM dbo.TonKho WHERE SoLuongTon < 0);

SELECT N'B đã chờ khóa (ms)' AS ChiSo, CAST(@ChoMs AS NVARCHAR(50)) AS GiaTri
UNION ALL SELECT N'Lỗi B nhận được', CONCAT(@SoLoi, N' ', ISNULL(@Loi, N'(không có lỗi)'))
UNION ALL SELECT N'Hóa đơn A / trạng thái', CONCAT(@A, N' / ', @TTA)
UNION ALL SELECT N'Hóa đơn B / trạng thái', CONCAT(@B, N' / ', @TTB)
UNION ALL SELECT N'Tồn cuối SP_DEMO tại KHO01', CAST(@Ton AS NVARCHAR(50))
UNION ALL SELECT N'Dòng tồn âm toàn hệ thống', CAST(@Am AS NVARCHAR(50))
UNION ALL SELECT N'Lệch TonKho / sổ (SP_DEMO)', CAST(@Lech AS NVARCHAR(50));

SELECT TOP (3) MaGiaoDich, NgayGiaoDich, LoaiGiaoDich, SoLuongThayDoi, SoDuSau, MaChungTu
FROM dbo.GiaoDichTonKho WHERE MaSP = N'SP_DEMO' AND MaKho = N'KHO01' ORDER BY MaGiaoDich DESC;

IF @SoLoi = 50001 AND @TTA = N'HOAN_TAT' AND @TTB = N'NHAP' AND @Ton = 0 AND @Am = 0 AND @Lech = 0
    PRINT N'DAT: chỉ một phiên bán được; phiên B nhận lỗi 50001 (BR01), tồn = 0, không âm, sổ tồn khớp.';
ELSE
    THROW 59002, N'SAI: xem bảng phía trên (nhớ chạy PHẦN 0, rồi PHẦN A, rồi PHẦN B trong lúc A còn giữ khóa).', 1;
IF @ChoMs < 1000
    PRINT N'Lưu ý: B chờ chưa tới 1 giây, có thể PHẦN A đã COMMIT trước khi B chạy (kết quả vẫn đúng nhưng chưa thấy cảnh tranh chấp khóa).';
GO

-- ======================================================================== Giải thích khi thuyết trình
-- usp_BienDongTon cập nhật tồn bằng một câu lệnh:  UPDATE TonKho ... WHERE ... AND SoLuongTon + @SoLuong >= 0
--   * Phiên A giữ khóa X trên dòng TonKho (KHO01, SP_DEMO) tới khi COMMIT.
--   * Phiên B phải chờ khóa đó. Khi A COMMIT, SQL Server đọc lại giá trị MỚI (0) và đánh giá lại điều kiện:
--     0 - 1 < 0 nên không có dòng nào được cập nhật, thủ tục THROW 50001 (BR01), giao dịch B rollback toàn bộ.
--   * Lớp bảo vệ cuối cùng: CHECK (SoLuongTon >= 0) trên bảng TonKho.
-- Mọi thủ tục duyệt chi tiết theo ORDER BY MaSP nên các giao dịch khóa dòng cùng thứ tự, tránh deadlock.
