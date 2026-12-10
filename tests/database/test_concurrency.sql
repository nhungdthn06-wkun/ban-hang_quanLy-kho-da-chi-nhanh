-- ============================================================================
-- tests/database/test_concurrency.sql  |  DT02 - Hai giao dịch cùng bán món hàng cuối cùng (BR01)
--
-- Mục tiêu: chứng minh tồn kho KHÔNG BAO GIỜ âm khi hai nhân viên cùng thanh toán sản phẩm chỉ còn 1 cái.
--
-- CÁCH CHẠY (VS Code + extension mssql, hoặc SSMS), kết nối database DT02 bằng tài khoản quản trị:
--   1. Mở file này ở HAI tab truy vấn: tab A và tab B (cùng kết nối DT02).
--   2. Tab A: bôi đen PHẦN 0 rồi chạy (Ctrl+Shift+E). Chuẩn bị sản phẩm chỉ còn đúng 1 cái và 2 hóa đơn nháp.
--   3. Tab A: bôi đen PHẦN A rồi chạy. A trừ tồn, GIỮ giao dịch 15 giây rồi mới COMMIT.
--   4. Trong 15 giây đó, sang tab B: bôi đen PHẦN B rồi chạy. B sẽ "treo" vì chờ khóa dòng của A.
--   5. Khi A COMMIT: B nhận lỗi BR01, tồn = 0. Phần B in kết quả DAT / SAI.
-- Bảng tạm toàn cục ##DemoDongThoi giữ mã 2 hóa đơn để tab B đọc được; tab A phải còn mở.
-- ============================================================================

-- ======================================================================== PHẦN 0: chuẩn bị (tab A)
SET NOCOUNT ON;
DECLARE @Kho NVARCHAR(10), @BanHang INT, @NVKho INT, @QLKho INT, @Admin INT, @KH1 INT, @KH2 INT,
        @SP NVARCHAR(30) = N'DEMO_CUOI', @Ton DECIMAL(18,3), @Phieu INT, @A INT, @B INT, @SL DECIMAL(18,3);

SELECT TOP (1) @Kho = pc.MaKho, @BanHang = pc.MaNV
FROM dbo.PhanCongKho pc JOIN dbo.NhanVien nv ON nv.MaNV = pc.MaNV
WHERE nv.MaVaiTro = N'NV_BAN_HANG' AND nv.TrangThai = 1 ORDER BY pc.MaKho, pc.MaNV;
SELECT @QLKho = MaNV FROM dbo.PhanCongKho WHERE MaKho = @Kho AND LoaiPhanCong = N'QUAN_LY';
SELECT TOP (1) @NVKho = pc.MaNV FROM dbo.PhanCongKho pc JOIN dbo.NhanVien nv ON nv.MaNV = pc.MaNV
WHERE pc.MaKho = @Kho AND nv.MaVaiTro = N'NV_KHO' ORDER BY pc.MaNV;
SELECT TOP (1) @Admin = MaNV FROM dbo.NhanVien WHERE MaVaiTro = N'QUAN_TRI' AND TrangThai = 1 ORDER BY MaNV;
SELECT TOP (1) @KH1 = MaKH FROM dbo.KhachHang WHERE TrangThai = 1 ORDER BY MaKH;
SELECT TOP (1) @KH2 = MaKH FROM dbo.KhachHang WHERE TrangThai = 1 AND MaKH <> @KH1 ORDER BY MaKH;

-- Sản phẩm demo riêng để không ảnh hưởng dữ liệu khác
IF NOT EXISTS (SELECT 1 FROM dbo.SanPham WHERE MaSP = @SP)
    INSERT INTO dbo.SanPham (MaSP, TenSP, MaDanhMuc, MaDVT)
    SELECT @SP, N'Sản phẩm demo đồng thời',
           (SELECT TOP (1) MaDanhMuc FROM dbo.DanhMucSanPham ORDER BY MaDanhMuc DESC),
           (SELECT TOP (1) MaDVT FROM dbo.DonViTinh ORDER BY MaDVT);
IF NOT EXISTS (SELECT 1 FROM dbo.GiaBan WHERE MaSP = @SP)
    EXEC dbo.usp_GiaBan_CapNhat @SP, 100000, @Admin;

-- Bỏ các hóa đơn nháp demo của lần chạy trước
DECLARE @Cu INT;
WHILE 1 = 1
BEGIN
    SET @Cu = (SELECT TOP (1) h.MaHoaDon FROM dbo.HoaDon h
               WHERE h.TrangThai = N'NHAP' AND h.NguoiLap = @BanHang
                 AND EXISTS (SELECT 1 FROM dbo.ChiTietHoaDon c WHERE c.MaHoaDon = h.MaHoaDon AND c.MaSP = @SP));
    IF @Cu IS NULL BREAK;
    EXEC dbo.usp_HoaDon_XoaNhap @Cu, @BanHang;
END;

-- Đưa tồn về đúng 1 bằng chứng từ thật (phiếu nhập hoặc phiếu xuất hao hụt) để sổ tồn kho vẫn khớp
SET @Ton = ISNULL((SELECT SoLuongTon FROM dbo.TonKho WHERE MaSP = @SP AND MaKho = @Kho), 0);
IF @Ton < 1
BEGIN
    SET @SL = 1 - @Ton;
    EXEC dbo.usp_PhieuNhap_Tao @Kho, N'NCC01', @NVKho, @Phieu OUTPUT;
    INSERT INTO dbo.ChiTietPhieuNhap (MaPhieuNhap, MaSP, SoLuong, DonGiaNhap) VALUES (@Phieu, @SP, @SL, 80000);
    EXEC dbo.usp_PhieuNhap_GuiDuyet @Phieu;
    EXEC dbo.usp_PhieuNhap_Duyet @Phieu, @QLKho;
END
ELSE IF @Ton > 1
BEGIN
    SET @SL = @Ton - 1;
    EXEC dbo.usp_PhieuXuat_Tao @Kho, N'HAO_HUT', NULL, @NVKho, @Phieu OUTPUT;
    INSERT INTO dbo.ChiTietPhieuXuat (MaPhieuXuat, MaSP, SoLuong) VALUES (@Phieu, @SP, @SL);
    EXEC dbo.usp_PhieuXuat_GuiDuyet @Phieu;
    EXEC dbo.usp_PhieuXuat_Duyet @Phieu, @QLKho;
END;

-- Hai hóa đơn nháp, mỗi hóa đơn mua 1 cái
EXEC dbo.usp_HoaDon_Tao @Kho, @KH1, @BanHang, @A OUTPUT;
EXEC dbo.usp_HoaDon_ThemSanPham @A, @SP, 1;
EXEC dbo.usp_HoaDon_Tao @Kho, @KH2, @BanHang, @B OUTPUT;
EXEC dbo.usp_HoaDon_ThemSanPham @B, @SP, 1;

IF OBJECT_ID(N'tempdb..##DemoDongThoi') IS NOT NULL DROP TABLE ##DemoDongThoi;
SELECT @A AS HoaDonA, @B AS HoaDonB, @Kho AS MaKho, @SP AS MaSP INTO ##DemoDongThoi;
SELECT d.*, t.SoLuongTon AS TonHienTai_PhaiBang1
FROM ##DemoDongThoi d JOIN dbo.TonKho t ON t.MaSP = d.MaSP AND t.MaKho = d.MaKho;
GO

-- ======================================================================== PHẦN A: giao dịch A (tab A)
SET NOCOUNT ON;
DECLARE @A INT = (SELECT HoaDonA FROM ##DemoDongThoi);
BEGIN TRANSACTION;
    EXEC dbo.usp_HoaDon_ThanhToan @MaHoaDon = @A, @HinhThucThanhToan = N'TIEN_MAT';
    SELECT N'A đã trừ tồn, đang giữ khóa' AS TrangThai, t.SoLuongTon
    FROM dbo.TonKho t JOIN ##DemoDongThoi d ON d.MaSP = t.MaSP AND d.MaKho = t.MaKho;
    RAISERROR(N'A giữ giao dịch 15 giây: chạy PHẦN B ở tab B ngay bây giờ...', 0, 1) WITH NOWAIT;
    WAITFOR DELAY '00:00:15';
COMMIT;
PRINT N'A: COMMIT xong.';
GO

-- ======================================================================== PHẦN B: giao dịch B (tab B)
SET NOCOUNT ON;
DECLARE @A INT, @B INT, @Kho NVARCHAR(10), @SP NVARCHAR(30), @Loi NVARCHAR(400), @SoLoi INT, @BatDau DATETIME2 = SYSDATETIME();
SELECT @A = HoaDonA, @B = HoaDonB, @Kho = MaKho, @SP = MaSP FROM ##DemoDongThoi;
BEGIN TRY
    EXEC dbo.usp_HoaDon_ThanhToan @MaHoaDon = @B, @HinhThucThanhToan = N'TIEN_MAT';   -- sẽ chờ khóa của A
END TRY
BEGIN CATCH
    SELECT @SoLoi = ERROR_NUMBER(), @Loi = ERROR_MESSAGE();
END CATCH;

SELECT N'B đã chờ (ms)' AS ChiSo, CAST(DATEDIFF(MILLISECOND, @BatDau, SYSDATETIME()) AS NVARCHAR(50)) AS GiaTri
UNION ALL SELECT N'Lỗi B nhận được', ISNULL(@Loi, N'(không có lỗi)')
UNION ALL SELECT N'Trạng thái hóa đơn A', (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @A)
UNION ALL SELECT N'Trạng thái hóa đơn B', (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @B)
UNION ALL SELECT N'Tồn cuối', (SELECT CAST(SoLuongTon AS NVARCHAR(50)) FROM dbo.TonKho WHERE MaSP = @SP AND MaKho = @Kho);

SELECT CASE WHEN @SoLoi = 50001
             AND (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @A) = N'HOAN_TAT'
             AND (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @B) = N'NHAP'
             AND (SELECT SoLuongTon FROM dbo.TonKho WHERE MaSP = @SP AND MaKho = @Kho) = 0
             AND NOT EXISTS (SELECT 1 FROM dbo.vw_KiemTraNhatQuanTon WHERE MaSP = @SP)
            THEN N'DAT: chỉ một giao dịch bán được, B nhận lỗi BR01, tồn = 0, sổ tồn khớp'
            ELSE N'SAI: xem bảng phía trên (nhớ chạy PHẦN A trước, rồi PHẦN B trong lúc A còn chờ)' END AS KetQua;

SELECT TOP (3) MaGiaoDich, NgayGiaoDich, LoaiGiaoDich, SoLuongThayDoi, SoDuSau, MaChungTu
FROM dbo.GiaoDichTonKho WHERE MaSP = @SP AND MaKho = @Kho ORDER BY MaGiaoDich DESC;
GO

-- ======================================================================== Giải thích khi thuyết trình
-- usp_BienDongTon cập nhật bằng một câu lệnh:  UPDATE TonKho ... WHERE ... AND SoLuongTon + @SoLuong >= 0
--   * A giữ khóa X trên dòng TonKho tới khi COMMIT.
--   * B phải chờ khóa đó. Khi A COMMIT, SQL Server đọc lại giá trị MỚI (0) và đánh giá lại điều kiện:
--     0 - 1 < 0 nên không có dòng nào được cập nhật, thủ tục THROW 50001 (BR01), giao dịch B rollback toàn bộ.
--   * Lớp bảo vệ cuối cùng: CHECK (SoLuongTon >= 0) trong bảng TonKho.
-- Mọi thủ tục duyệt chi tiết theo ORDER BY MaSP nên các giao dịch khóa dòng cùng thứ tự, tránh deadlock.
