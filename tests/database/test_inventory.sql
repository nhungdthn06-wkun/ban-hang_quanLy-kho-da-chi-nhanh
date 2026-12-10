-- ============================================================================
-- tests/database/test_inventory.sql  |  DT02 - Kiểm thử nghiệp vụ tồn kho  |  Lê Trung Phúc
--
-- Chạy sau khi Flyway đã tạo bảng, nạp seed và các đối tượng trong database/programmability,
-- và đã chạy database/security/roles_permissions.sql lần 2:
--   sqlcmd -S localhost -E -C -I -f 65001 -b -d DT02 -i tests\database\test_inventory.sql
--
-- Không phụ thuộc mã nhân viên cố định: người dùng, kho, sản phẩm được tìm theo vai trò và phân công.
-- Mỗi kiểm tra ghi một dòng vào #KetQua (DAT / SAI). Cuối file in bảng tổng hợp và báo lỗi nếu có dòng SAI,
-- nên sqlcmd -b trả mã thoát khác 0 khi kiểm thử thất bại.
-- Lưu ý: kiểm thử TẠO dữ liệu thật (phiếu, hóa đơn...). Chỉ chạy trên CSDL phát triển.
-- ============================================================================
SET NOCOUNT ON;
SET XACT_ABORT OFF;
EXEC sys.sp_set_session_context @key = N'MaNV', @value = NULL;
GO

IF OBJECT_ID(N'tempdb..#KetQua') IS NOT NULL DROP TABLE #KetQua;
CREATE TABLE #KetQua (STT INT IDENTITY(1,1), Luong NVARCHAR(20), KiemTra NVARCHAR(200), KetQua NVARCHAR(4), ChiTiet NVARCHAR(400));

-- ---------------------------------------------------------------- Chuẩn bị: tìm người dùng, kho, sản phẩm mẫu
IF OBJECT_ID(N'tempdb..#C') IS NOT NULL DROP TABLE #C;
CREATE TABLE #C (
    Kho NVARCHAR(10), KhoCungCN NVARCHAR(10), KhoKhacCN NVARCHAR(10),
    Admin INT, QLCN INT, QLKho INT, NVKho INT, BanHang INT, QLKhoKhac INT, NVKhoKhac INT, QLCNKhac INT,
    SP1 NVARCHAR(30), SP2 NVARCHAR(30), SP3 NVARCHAR(30), KH INT);

DECLARE @Kho NVARCHAR(10) = (
    SELECT TOP (1) pc.MaKho FROM dbo.PhanCongKho pc JOIN dbo.NhanVien nv ON nv.MaNV = pc.MaNV
    WHERE nv.MaVaiTro = N'NV_BAN_HANG' AND nv.TrangThai = 1
      AND EXISTS (SELECT 1 FROM dbo.PhanCongKho q WHERE q.MaKho = pc.MaKho AND q.LoaiPhanCong = N'QUAN_LY')
      AND EXISTS (SELECT 1 FROM dbo.PhanCongKho q JOIN dbo.NhanVien n2 ON n2.MaNV = q.MaNV
                  WHERE q.MaKho = pc.MaKho AND n2.MaVaiTro = N'NV_KHO')
    ORDER BY pc.MaKho);
DECLARE @CN NVARCHAR(10) = (SELECT MaChiNhanh FROM dbo.Kho WHERE MaKho = @Kho);
DECLARE @KhoKhac NVARCHAR(10) = (
    SELECT TOP (1) k.MaKho FROM dbo.Kho k
    WHERE k.MaChiNhanh <> @CN
      AND EXISTS (SELECT 1 FROM dbo.PhanCongKho q WHERE q.MaKho = k.MaKho AND q.LoaiPhanCong = N'QUAN_LY')
      AND EXISTS (SELECT 1 FROM dbo.PhanCongKho q JOIN dbo.NhanVien n2 ON n2.MaNV = q.MaNV
                  WHERE q.MaKho = k.MaKho AND n2.MaVaiTro = N'NV_KHO')
    ORDER BY k.MaKho);
DECLARE @BanHang INT = (SELECT TOP (1) pc.MaNV FROM dbo.PhanCongKho pc JOIN dbo.NhanVien nv ON nv.MaNV = pc.MaNV
                        WHERE pc.MaKho = @Kho AND nv.MaVaiTro = N'NV_BAN_HANG' ORDER BY pc.MaNV);

INSERT INTO #C
SELECT @Kho,
       -- Kho NV bán hàng KHÔNG được phân công (để thử BR09): ưu tiên cùng chi nhánh, không có thì lấy kho chi nhánh khác
       (SELECT TOP (1) k.MaKho FROM dbo.Kho k WHERE k.MaKho <> @Kho
          AND NOT EXISTS (SELECT 1 FROM dbo.PhanCongKho q WHERE q.MaKho = k.MaKho AND q.MaNV = @BanHang)
        ORDER BY CASE WHEN k.MaChiNhanh = @CN THEN 0 ELSE 1 END, k.MaKho),
       @KhoKhac,
       (SELECT TOP (1) MaNV FROM dbo.NhanVien WHERE MaVaiTro = N'QUAN_TRI' AND TrangThai = 1 ORDER BY MaNV),
       (SELECT TOP (1) MaNV FROM dbo.NhanVien WHERE MaVaiTro = N'QL_CHI_NHANH' AND MaChiNhanh = @CN AND TrangThai = 1 ORDER BY MaNV),
       (SELECT MaNV FROM dbo.PhanCongKho WHERE MaKho = @Kho AND LoaiPhanCong = N'QUAN_LY'),
       (SELECT TOP (1) pc.MaNV FROM dbo.PhanCongKho pc JOIN dbo.NhanVien nv ON nv.MaNV = pc.MaNV
         WHERE pc.MaKho = @Kho AND nv.MaVaiTro = N'NV_KHO' ORDER BY pc.MaNV),
       @BanHang,
       (SELECT MaNV FROM dbo.PhanCongKho WHERE MaKho = @KhoKhac AND LoaiPhanCong = N'QUAN_LY'),
       (SELECT TOP (1) pc.MaNV FROM dbo.PhanCongKho pc JOIN dbo.NhanVien nv ON nv.MaNV = pc.MaNV
         WHERE pc.MaKho = @KhoKhac AND nv.MaVaiTro = N'NV_KHO' ORDER BY pc.MaNV),
       (SELECT TOP (1) nv.MaNV FROM dbo.NhanVien nv JOIN dbo.Kho k ON k.MaChiNhanh = nv.MaChiNhanh
         WHERE k.MaKho = @KhoKhac AND nv.MaVaiTro = N'QL_CHI_NHANH' AND nv.TrangThai = 1 ORDER BY nv.MaNV),
       NULL, NULL, NULL,
       (SELECT TOP (1) MaKH FROM dbo.KhachHang WHERE TrangThai = 1 ORDER BY MaKH);

-- Ba sản phẩm còn hàng nhiều tại kho chính, có giá bán, đang kinh doanh
;WITH sp AS (
    SELECT t.MaSP, ROW_NUMBER() OVER (ORDER BY t.MaSP) AS rn
    FROM dbo.TonKho t JOIN dbo.GiaBan g ON g.MaSP = t.MaSP JOIN dbo.SanPham s ON s.MaSP = t.MaSP
    WHERE t.MaKho = @Kho AND t.SoLuongTon >= 50 AND s.TrangThai = 1)
UPDATE #C SET SP1 = (SELECT MaSP FROM sp WHERE rn = 1),
              SP2 = (SELECT MaSP FROM sp WHERE rn = 2),
              SP3 = (SELECT MaSP FROM sp WHERE rn = 3);

SELECT * FROM #C;
IF EXISTS (SELECT 1 FROM #C WHERE Kho IS NULL OR KhoCungCN IS NULL OR KhoKhacCN IS NULL OR Admin IS NULL OR QLCN IS NULL
           OR QLKho IS NULL OR NVKho IS NULL OR BanHang IS NULL OR QLKhoKhac IS NULL OR NVKhoKhac IS NULL
           OR QLCNKhac IS NULL OR SP1 IS NULL OR SP3 IS NULL OR KH IS NULL)
    THROW 59999, N'Dữ liệu seed chưa đủ để kiểm thử (cần >= 2 chi nhánh, mỗi chi nhánh có QL chi nhánh, QL kho, NV kho, NV bán hàng).', 1;
GO

-- ============================================================================ LUỒNG 1: Đổi giá và tra giá theo thời điểm
DECLARE @Admin INT, @BanHang INT, @SP1 NVARCHAR(30);
SELECT @Admin = Admin, @BanHang = BanHang, @SP1 = SP1 FROM #C;
DECLARE @GiaCu DECIMAL(18,2) = (SELECT GiaBan FROM dbo.GiaBan WHERE MaSP = @SP1);
DECLARE @GiaMoi DECIMAL(18,2) = @GiaCu + 1000;
DECLARE @TruocKhiDoi DATETIME2(0) = SYSUTCDATETIME();   -- Temporal Table lưu theo giờ UTC
WAITFOR DELAY '00:00:01.100';
EXEC dbo.usp_GiaBan_CapNhat @MaSP = @SP1, @GiaMoi = @GiaMoi, @NguoiCapNhat = @Admin;

INSERT INTO #KetQua SELECT N'1 Giá', N'Admin đổi giá: giá hiện hành = giá mới (BR02)',
    CASE WHEN (SELECT GiaBan FROM dbo.GiaBan WHERE MaSP = @SP1) = @GiaMoi THEN N'DAT' ELSE N'SAI' END, NULL;
INSERT INTO #KetQua SELECT N'1 Giá', N'fn_GiaTaiThoiDiem trả về giá cũ trước lúc đổi (UC05)',
    CASE WHEN (SELECT GiaBan FROM dbo.fn_GiaTaiThoiDiem(@SP1, @TruocKhiDoi)) = @GiaCu THEN N'DAT' ELSE N'SAI' END, NULL;
INSERT INTO #KetQua SELECT N'1 Giá', N'Nhật ký ghi giá cũ và giá mới (BR10)',
    CASE WHEN EXISTS (SELECT 1 FROM dbo.NhatKyKiemToan WHERE TenBang = N'GiaBan' AND KhoaBanGhi = @SP1
                      AND TRY_CAST(GiaTriCu AS DECIMAL(18,2)) = @GiaCu AND TRY_CAST(GiaTriMoi AS DECIMAL(18,2)) = @GiaMoi)
         THEN N'DAT' ELSE N'SAI' END, NULL;
BEGIN TRY
    EXEC dbo.usp_GiaBan_CapNhat @SP1, 1000, @BanHang;
    INSERT INTO #KetQua VALUES (N'1 Giá', N'NV bán hàng không được đổi giá (BR02)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'1 Giá', N'NV bán hàng không được đổi giá (BR02)',
        CASE WHEN ERROR_NUMBER() = 50120 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
GO

-- ============================================================================ LUỒNG 2: Nhập kho
DECLARE @Kho NVARCHAR(10), @NVKho INT, @QLKho INT, @QLKhoKhac INT, @SP1 NVARCHAR(30), @SP2 NVARCHAR(30);
SELECT @Kho = Kho, @NVKho = NVKho, @QLKho = QLKho, @QLKhoKhac = QLKhoKhac, @SP1 = SP1, @SP2 = SP2 FROM #C;
DECLARE @PN INT, @Ton1 DECIMAL(18,3), @Ton2 DECIMAL(18,3), @SoGD INT;
SELECT @Ton1 = SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP1;
SELECT @Ton2 = SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP2;

EXEC dbo.usp_PhieuNhap_Tao @MaKho = @Kho, @MaNCC = N'NCC01', @NguoiLap = @NVKho, @MaPhieuNhap = @PN OUTPUT;
INSERT INTO dbo.ChiTietPhieuNhap (MaPhieuNhap, MaSP, SoLuong, DonGiaNhap) VALUES (@PN, @SP1, 10, 50000), (@PN, @SP2, 5, 70000);
EXEC dbo.usp_PhieuNhap_GuiDuyet @PN;

INSERT INTO #KetQua SELECT N'2 Nhập', N'Gửi duyệt chưa làm thay đổi tồn kho (BR07)',
    CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP1) = @Ton1 THEN N'DAT' ELSE N'SAI' END, NULL;
BEGIN TRY
    EXEC dbo.usp_PhieuNhap_Duyet @PN, @NVKho;
    INSERT INTO #KetQua VALUES (N'2 Nhập', N'Người lập không tự duyệt (BR13)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'2 Nhập', N'Người lập không tự duyệt (BR13)', CASE WHEN ERROR_NUMBER() = 50004 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
BEGIN TRY
    EXEC dbo.usp_PhieuNhap_Duyet @PN, @QLKhoKhac;
    INSERT INTO #KetQua VALUES (N'2 Nhập', N'QL kho khác chi nhánh không duyệt được (BR09)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'2 Nhập', N'QL kho khác chi nhánh không duyệt được (BR09)', CASE WHEN ERROR_NUMBER() = 50005 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;

SELECT @SoGD = COUNT(*) FROM dbo.GiaoDichTonKho;
EXEC dbo.usp_PhieuNhap_Duyet @PN, @QLKho;
INSERT INTO #KetQua SELECT N'2 Nhập', N'QL kho duyệt: tồn tăng đúng số lượng nhập',
    CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP1) = @Ton1 + 10
          AND (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP2) = @Ton2 + 5 THEN N'DAT' ELSE N'SAI' END, NULL;
INSERT INTO #KetQua SELECT N'2 Nhập', N'Ghi 2 dòng sổ GiaoDichTonKho loại NHAP',
    CASE WHEN (SELECT COUNT(*) FROM dbo.GiaoDichTonKho) = @SoGD + 2 THEN N'DAT' ELSE N'SAI' END, NULL;
INSERT INTO #KetQua SELECT N'2 Nhập', N'Nhật ký ghi hành động DUYET (BR10)',
    CASE WHEN EXISTS (SELECT 1 FROM dbo.NhatKyKiemToan n JOIN dbo.PhieuNhap p ON p.SoChungTu = n.KhoaBanGhi
                      WHERE p.MaPhieuNhap = @PN AND n.HanhDong = N'DUYET') THEN N'DAT' ELSE N'SAI' END, NULL;
BEGIN TRY
    UPDATE dbo.ChiTietPhieuNhap SET SoLuong = 999 WHERE MaPhieuNhap = @PN;
    INSERT INTO #KetQua VALUES (N'2 Nhập', N'Không sửa được chi tiết phiếu đã chốt (BR07)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'2 Nhập', N'Không sửa được chi tiết phiếu đã chốt (BR07)', CASE WHEN ERROR_NUMBER() = 50102 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
BEGIN TRY
    UPDATE dbo.PhieuNhap SET TrangThai = N'NHAP' WHERE MaPhieuNhap = @PN;
    INSERT INTO #KetQua VALUES (N'2 Nhập', N'Không quay lui trạng thái (BR07)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'2 Nhập', N'Không quay lui trạng thái (BR07)', CASE WHEN ERROR_NUMBER() = 50110 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;

-- Hủy phiếu nháp: không ảnh hưởng tồn kho, có nhật ký HUY
DECLARE @PN2 INT;
EXEC dbo.usp_PhieuNhap_Tao @Kho, N'NCC01', @NVKho, @PN2 OUTPUT;
EXEC dbo.usp_ChungTu_Huy N'PN', @PN2, @NVKho;
INSERT INTO #KetQua SELECT N'2 Nhập', N'Hủy phiếu nháp: trạng thái HUY, có nhật ký',
    CASE WHEN (SELECT TrangThai FROM dbo.PhieuNhap WHERE MaPhieuNhap = @PN2) = N'HUY'
          AND EXISTS (SELECT 1 FROM dbo.NhatKyKiemToan n JOIN dbo.PhieuNhap p ON p.SoChungTu = n.KhoaBanGhi
                      WHERE p.MaPhieuNhap = @PN2 AND n.HanhDong = N'HUY') THEN N'DAT' ELSE N'SAI' END, NULL;
EXEC sys.sp_set_session_context @key = N'MaNV', @value = NULL;
GO

-- ============================================================================ LUỒNG 3: Xuất khác (hủy hỏng) và chống âm kho
DECLARE @Kho NVARCHAR(10), @NVKho INT, @QLKho INT, @SP3 NVARCHAR(30);
SELECT @Kho = Kho, @NVKho = NVKho, @QLKho = QLKho, @SP3 = SP3 FROM #C;
DECLARE @PX INT, @Ton DECIMAL(18,3);
SELECT @Ton = SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP3;

BEGIN TRY
    EXEC dbo.usp_PhieuXuat_Tao @Kho, N'HUY_HONG', N'NCC01', @NVKho, @PX OUTPUT;
    INSERT INTO #KetQua VALUES (N'3 Xuất', N'Xuất hủy hỏng không được ghi nhà cung cấp', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'3 Xuất', N'Xuất hủy hỏng không được ghi nhà cung cấp', CASE WHEN ERROR_NUMBER() = 50011 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;

EXEC dbo.usp_PhieuXuat_Tao @Kho, N'HUY_HONG', NULL, @NVKho, @PX OUTPUT;
INSERT INTO dbo.ChiTietPhieuXuat (MaPhieuXuat, MaSP, SoLuong) VALUES (@PX, @SP3, @Ton + 1);   -- nhiều hơn tồn
EXEC dbo.usp_PhieuXuat_GuiDuyet @PX;
BEGIN TRY
    EXEC dbo.usp_PhieuXuat_Duyet @PX, @QLKho;
    INSERT INTO #KetQua VALUES (N'3 Xuất', N'Duyệt xuất vượt tồn bị chặn (BR01)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'3 Xuất', N'Duyệt xuất vượt tồn bị chặn (BR01)', CASE WHEN ERROR_NUMBER() = 50001 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
INSERT INTO #KetQua SELECT N'3 Xuất', N'Bị chặn thì tồn không đổi, phiếu vẫn chờ duyệt (rollback)',
    CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP3) = @Ton
          AND (SELECT TrangThai FROM dbo.PhieuXuat WHERE MaPhieuXuat = @PX) = N'CHO_DUYET' THEN N'DAT' ELSE N'SAI' END, NULL;
EXEC dbo.usp_PhieuXuat_Duyet @PX, @QLKho, @DongY = 0;   -- từ chối phiếu sai
INSERT INTO #KetQua SELECT N'3 Xuất', N'Từ chối phiếu: trạng thái TU_CHOI, tồn không đổi',
    CASE WHEN (SELECT TrangThai FROM dbo.PhieuXuat WHERE MaPhieuXuat = @PX) = N'TU_CHOI'
          AND (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP3) = @Ton THEN N'DAT' ELSE N'SAI' END, NULL;

DECLARE @PX2 INT;
EXEC dbo.usp_PhieuXuat_Tao @Kho, N'HAO_HUT', NULL, @NVKho, @PX2 OUTPUT;
INSERT INTO dbo.ChiTietPhieuXuat (MaPhieuXuat, MaSP, SoLuong) VALUES (@PX2, @SP3, 2);
EXEC dbo.usp_PhieuXuat_GuiDuyet @PX2;
EXEC dbo.usp_PhieuXuat_Duyet @PX2, @QLKho;
INSERT INTO #KetQua SELECT N'3 Xuất', N'Duyệt xuất hao hụt 2: tồn giảm 2',
    CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP3) = @Ton - 2 THEN N'DAT' ELSE N'SAI' END, NULL;
BEGIN TRY
    UPDATE dbo.TonKho SET SoLuongTon = -1 WHERE MaKho = @Kho AND MaSP = @SP3;
    INSERT INTO #KetQua VALUES (N'3 Xuất', N'CHECK chặn tồn âm ở mức bảng', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'3 Xuất', N'CHECK chặn tồn âm ở mức bảng', CASE WHEN ERROR_NUMBER() = 547 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
GO

-- ============================================================================ LUỒNG 4: Bán hàng
DECLARE @Kho NVARCHAR(10), @KhoCungCN NVARCHAR(10), @BanHang INT, @KH INT, @SP1 NVARCHAR(30), @SP2 NVARCHAR(30), @SP3 NVARCHAR(30);
SELECT @Kho = Kho, @KhoCungCN = KhoCungCN, @BanHang = BanHang, @KH = KH, @SP1 = SP1, @SP2 = SP2, @SP3 = SP3 FROM #C;
DECLARE @HD INT, @Ton2 DECIMAL(18,3), @Gia1 DECIMAL(18,2);
SELECT @Ton2 = SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP2;
SELECT @Gia1 = GiaBan FROM dbo.GiaBan WHERE MaSP = @SP1;

EXEC dbo.usp_HoaDon_Tao @MaKho = @Kho, @MaKH = @KH, @NguoiLap = @BanHang, @MaHoaDon = @HD OUTPUT;
EXEC dbo.usp_HoaDon_ThemSanPham @HD, @SP2, 1;
EXEC dbo.usp_HoaDon_ThemSanPham @HD, @SP2, 1;   -- cộng dồn thành 2
EXEC dbo.usp_HoaDon_ThemSanPham @HD, @SP1, 1;
EXEC dbo.usp_HoaDon_ThemSanPham @HD, @SP3, 1;
EXEC dbo.usp_HoaDon_XoaSanPham @HD, @SP3;        -- bỏ dòng SP3

INSERT INTO #KetQua SELECT N'4 Bán', N'Trigger tính TongTien = SUM(ThanhTien) (BR05)',
    CASE WHEN (SELECT TongTien FROM dbo.HoaDon WHERE MaHoaDon = @HD) = (SELECT SUM(ThanhTien) FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @HD)
          AND (SELECT COUNT(*) FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @HD) = 2 THEN N'DAT' ELSE N'SAI' END, NULL;
INSERT INTO #KetQua SELECT N'4 Bán', N'Đơn giá chốt theo giá hiện hành lúc thêm (BR02)',
    CASE WHEN (SELECT DonGiaBan FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @HD AND MaSP = @SP1) = @Gia1 THEN N'DAT' ELSE N'SAI' END, NULL;
INSERT INTO #KetQua SELECT N'4 Bán', N'Hóa đơn nháp chưa trừ tồn',
    CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP2) = @Ton2 THEN N'DAT' ELSE N'SAI' END, NULL;

EXEC dbo.usp_HoaDon_ThanhToan @HD, N'TIEN_MAT';
INSERT INTO #KetQua SELECT N'4 Bán', N'Thanh toán: HOAN_TAT, trừ tồn 2',
    CASE WHEN (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @HD) = N'HOAN_TAT'
          AND (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP2) = @Ton2 - 2 THEN N'DAT' ELSE N'SAI' END, NULL;
BEGIN TRY
    EXEC dbo.usp_HoaDon_ThemSanPham @HD, @SP3, 1;
    INSERT INTO #KetQua VALUES (N'4 Bán', N'Không thêm dòng vào hóa đơn đã thanh toán (BR07)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'4 Bán', N'Không thêm dòng vào hóa đơn đã thanh toán (BR07)', CASE WHEN ERROR_NUMBER() = 50003 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
BEGIN TRY
    DECLARE @HDx INT;
    EXEC dbo.usp_HoaDon_Tao @KhoCungCN, @KH, @BanHang, @HDx OUTPUT;
    INSERT INTO #KetQua VALUES (N'4 Bán', N'Không bán từ kho không được phân công (BR09)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'4 Bán', N'Không bán từ kho không được phân công (BR09)', CASE WHEN ERROR_NUMBER() = 50009 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
BEGIN TRY
    DECLARE @HDy INT, @TonSP3 DECIMAL(18,3) = (SELECT SoLuongTon + 1 FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP3);
    EXEC dbo.usp_HoaDon_Tao @Kho, @KH, @BanHang, @HDy OUTPUT;
    EXEC dbo.usp_HoaDon_ThemSanPham @HDy, @SP3, @TonSP3;
    INSERT INTO #KetQua VALUES (N'4 Bán', N'Thêm số lượng vượt tồn bị chặn (BR01)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'4 Bán', N'Thêm số lượng vượt tồn bị chặn (BR01)', CASE WHEN ERROR_NUMBER() = 50001 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
-- Bỏ hóa đơn nháp vừa tạo dở
DECLARE @HDz INT = (SELECT MAX(MaHoaDon) FROM dbo.HoaDon WHERE TrangThai = N'NHAP' AND NguoiLap = @BanHang);
IF @HDz IS NOT NULL EXEC dbo.usp_HoaDon_XoaNhap @HDz, @BanHang;
INSERT INTO #KetQua SELECT N'4 Bán', N'Bỏ hóa đơn nháp (usp_HoaDon_XoaNhap)',
    CASE WHEN @HDz IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HoaDon WHERE MaHoaDon = @HDz) THEN N'DAT' ELSE N'SAI' END, NULL;
IF OBJECT_ID(N'tempdb..#HD') IS NOT NULL DROP TABLE #HD;
SELECT @HD AS MaHoaDon INTO #HD;
GO

-- ============================================================================ LUỒNG 5: Đổi trả và hủy hóa đơn
DECLARE @Kho NVARCHAR(10), @BanHang INT, @QLKho INT, @QLCN INT, @QLCNKhac INT, @SP2 NVARCHAR(30), @KH INT;
SELECT @Kho = Kho, @BanHang = BanHang, @QLKho = QLKho, @QLCN = QLCN, @QLCNKhac = QLCNKhac, @SP2 = SP2, @KH = KH FROM #C;
DECLARE @HD INT = (SELECT MaHoaDon FROM #HD), @YC INT, @Ton DECIMAL(18,3), @Json NVARCHAR(200);
SELECT @Ton = SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP2;

SET @Json = CONCAT(N'[{"MaSP":"', @SP2, N'","SoLuong":5}]');
BEGIN TRY
    EXEC dbo.usp_YeuCau_Tao @HD, N'DOI_TRA', @BanHang, N'Thử trả quá', @Json, @YC OUTPUT;
    INSERT INTO #KetQua VALUES (N'5 Đổi trả', N'Không trả nhiều hơn số đã bán (BR08)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'5 Đổi trả', N'Không trả nhiều hơn số đã bán (BR08)', CASE WHEN ERROR_NUMBER() = 50018 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;

SET @Json = CONCAT(N'[{"MaSP":"', @SP2, N'","SoLuong":1}]');
EXEC dbo.usp_YeuCau_Tao @HD, N'DOI_TRA', @BanHang, N'Hàng lỗi', @Json, @YC OUTPUT;
INSERT INTO #KetQua SELECT N'5 Đổi trả', N'Tạo yêu cầu: hóa đơn chuyển CHO_DUYET_DOI_TRA',
    CASE WHEN (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @HD) = N'CHO_DUYET_DOI_TRA' THEN N'DAT' ELSE N'SAI' END, NULL;
BEGIN TRY
    EXEC dbo.usp_YeuCau_Duyet @YC, @QLKho;
    INSERT INTO #KetQua VALUES (N'5 Đổi trả', N'QL kho không duyệt đổi trả (UC16)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'5 Đổi trả', N'QL kho không duyệt đổi trả (UC16)', CASE WHEN ERROR_NUMBER() = 50005 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
BEGIN TRY
    EXEC dbo.usp_YeuCau_Duyet @YC, @QLCNKhac;
    INSERT INTO #KetQua VALUES (N'5 Đổi trả', N'QL chi nhánh khác không duyệt được (BR09)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'5 Đổi trả', N'QL chi nhánh khác không duyệt được (BR09)', CASE WHEN ERROR_NUMBER() = 50005 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
EXEC dbo.usp_YeuCau_Duyet @YC, @QLCN;
INSERT INTO #KetQua SELECT N'5 Đổi trả', N'QL chi nhánh duyệt: nhập lại 1 vào đúng kho bán, hóa đơn DA_DOI_TRA',
    CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP2) = @Ton + 1
          AND (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @HD) = N'DA_DOI_TRA' THEN N'DAT' ELSE N'SAI' END, NULL;

-- Hủy phần còn lại của hóa đơn: trả lại toàn bộ số chưa trả
DECLARE @YC2 INT;
EXEC dbo.usp_YeuCau_Tao @HD, N'HUY', @BanHang, N'Khách hủy đơn', NULL, @YC2 OUTPUT;
EXEC dbo.usp_YeuCau_Duyet @YC2, @QLCN;
INSERT INTO #KetQua SELECT N'5 Đổi trả', N'Hủy hóa đơn: DA_HUY, tồn trở về như trước khi bán',
    CASE WHEN (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @HD) = N'DA_HUY'
          AND (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP2) = @Ton + 2 THEN N'DAT' ELSE N'SAI' END, NULL;
INSERT INTO #KetQua SELECT N'5 Đổi trả', N'Doanh thu thuần của hóa đơn đã hủy = 0',
    CASE WHEN (SELECT SUM(cthd.SoLuong * cthd.DonGiaBan) FROM dbo.ChiTietHoaDon cthd WHERE cthd.MaHoaDon = @HD)
            = (SELECT SUM(ct.SoLuongTra * cthd.DonGiaBan) FROM dbo.ChiTietDoiTra ct
               JOIN dbo.YeuCauHuyDoiTra y ON y.MaYeuCau = ct.MaYeuCau AND y.TrangThai = N'DA_DUYET'
               JOIN dbo.ChiTietHoaDon cthd ON cthd.MaHoaDon = ct.MaHoaDon AND cthd.MaSP = ct.MaSP
               WHERE ct.MaHoaDon = @HD) THEN N'DAT' ELSE N'SAI' END, NULL;
EXEC sys.sp_set_session_context @key = N'MaNV', @value = NULL;
GO

-- ============================================================================ LUỒNG 6: Điều chuyển khác chi nhánh, nhận thiếu
DECLARE @Kho NVARCHAR(10), @KhoKhac NVARCHAR(10), @QLKho INT, @QLCN INT, @NVKho INT, @NVKhoKhac INT, @QLCNKhac INT, @SP2 NVARCHAR(30);
SELECT @Kho = Kho, @KhoKhac = KhoKhacCN, @QLKho = QLKho, @QLCN = QLCN, @NVKho = NVKho, @NVKhoKhac = NVKhoKhac,
       @QLCNKhac = QLCNKhac, @SP2 = SP2 FROM #C;
DECLARE @DC INT, @TonNguon DECIMAL(18,3), @TonDich DECIMAL(18,3);
SELECT @TonNguon = SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP2;
SELECT @TonDich = ISNULL((SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @KhoKhac AND MaSP = @SP2), 0);

EXEC dbo.usp_DieuChuyen_Tao @Kho, @KhoKhac, @QLCNKhac, @DC OUTPUT;     -- QL chi nhánh bên nhận lập phiếu
INSERT INTO dbo.ChiTietDieuChuyen (MaPhieuDC, MaSP, SoLuongXuat) VALUES (@DC, @SP2, 3);
EXEC dbo.usp_DieuChuyen_GuiDuyet @DC;
BEGIN TRY
    EXEC dbo.usp_DieuChuyen_Duyet @DC, @QLKho;
    INSERT INTO #KetQua VALUES (N'6 Điều chuyển', N'Khác chi nhánh: QL kho nguồn không đủ thẩm quyền (UC09)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'6 Điều chuyển', N'Khác chi nhánh: QL kho nguồn không đủ thẩm quyền (UC09)', CASE WHEN ERROR_NUMBER() = 50005 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
EXEC dbo.usp_DieuChuyen_Duyet @DC, @QLCN;
BEGIN TRY
    UPDATE dbo.ChiTietDieuChuyen SET SoLuongXuat = 100 WHERE MaPhieuDC = @DC;
    INSERT INTO #KetQua VALUES (N'6 Điều chuyển', N'Phiếu đã duyệt không sửa được chi tiết (BR07)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'6 Điều chuyển', N'Phiếu đã duyệt không sửa được chi tiết (BR07)', CASE WHEN ERROR_NUMBER() = 50106 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;

EXEC dbo.usp_DieuChuyen_XuatHang @DC, @NVKho;
INSERT INTO #KetQua SELECT N'6 Điều chuyển', N'Bước 1 xuất hàng: trừ kho nguồn, kho đích chưa cộng (BR06)',
    CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP2) = @TonNguon - 3
          AND ISNULL((SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @KhoKhac AND MaSP = @SP2), 0) = @TonDich
          AND (SELECT TrangThai FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @DC) = N'DANG_VAN_CHUYEN' THEN N'DAT' ELSE N'SAI' END, NULL;

UPDATE dbo.ChiTietDieuChuyen SET SoLuongNhan = 2 WHERE MaPhieuDC = @DC;   -- nhận thiếu, chưa ghi lý do
BEGIN TRY
    EXEC dbo.usp_DieuChuyen_NhanHang @DC, @NVKhoKhac;
    INSERT INTO #KetQua VALUES (N'6 Điều chuyển', N'Nhận thiếu bắt buộc ghi lý do (BR06)', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'6 Điều chuyển', N'Nhận thiếu bắt buộc ghi lý do (BR06)', CASE WHEN ERROR_NUMBER() = 50012 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
UPDATE dbo.ChiTietDieuChuyen SET LyDoChenhLech = N'Vỡ 1 khi vận chuyển' WHERE MaPhieuDC = @DC;
EXEC dbo.usp_DieuChuyen_NhanHang @DC, @NVKhoKhac;
INSERT INTO #KetQua SELECT N'6 Điều chuyển', N'Bước 2 nhận hàng: kho đích +2, HOAN_TAT, chênh lệch 1',
    CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @KhoKhac AND MaSP = @SP2) = @TonDich + 2
          AND (SELECT TrangThai FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @DC) = N'HOAN_TAT'
          AND (SELECT ChenhLech FROM dbo.ChiTietDieuChuyen WHERE MaPhieuDC = @DC AND MaSP = @SP2) = 1 THEN N'DAT' ELSE N'SAI' END, NULL;
GO

-- ============================================================================ LUỒNG 7: Kiểm kê
DECLARE @Kho NVARCHAR(10), @NVKho INT, @QLKho INT, @SP1 NVARCHAR(30);
SELECT @Kho = Kho, @NVKho = NVKho, @QLKho = QLKho, @SP1 = SP1 FROM #C;
DECLARE @KK INT, @Ton DECIMAL(18,3);
SELECT @Ton = SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP1;

EXEC dbo.usp_KiemKe_Tao @Kho, @NVKho, @KK OUTPUT;
INSERT INTO #KetQua SELECT N'7 Kiểm kê', N'Tạo phiếu: chụp đủ tồn sổ của kho',
    CASE WHEN (SELECT COUNT(*) FROM dbo.ChiTietKiemKe WHERE MaPhieuKK = @KK) = (SELECT COUNT(*) FROM dbo.TonKho WHERE MaKho = @Kho)
         THEN N'DAT' ELSE N'SAI' END, NULL;
BEGIN TRY
    EXEC dbo.usp_KiemKe_GuiDuyet @KK;
    INSERT INTO #KetQua VALUES (N'7 Kiểm kê', N'Chưa nhập đủ số thực tế thì không gửi duyệt', N'SAI', N'Không báo lỗi');
END TRY BEGIN CATCH
    INSERT INTO #KetQua VALUES (N'7 Kiểm kê', N'Chưa nhập đủ số thực tế thì không gửi duyệt', CASE WHEN ERROR_NUMBER() = 50013 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
END CATCH;
UPDATE dbo.ChiTietKiemKe SET SoLuongThucTe = SoLuongSo WHERE MaPhieuKK = @KK;
UPDATE dbo.ChiTietKiemKe SET SoLuongThucTe = SoLuongSo - 3 WHERE MaPhieuKK = @KK AND MaSP = @SP1;
EXEC dbo.usp_KiemKe_GuiDuyet @KK;
INSERT INTO #KetQua SELECT N'7 Kiểm kê', N'Chờ duyệt: tồn chưa đổi (BR07)',
    CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP1) = @Ton THEN N'DAT' ELSE N'SAI' END, NULL;
EXEC dbo.usp_KiemKe_Duyet @KK, @QLKho;
INSERT INTO #KetQua SELECT N'7 Kiểm kê', N'Duyệt: tồn điều chỉnh theo chênh lệch (-3)',
    CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP1) = @Ton - 3 THEN N'DAT' ELSE N'SAI' END, NULL;
GO

-- ============================================================================ LUỒNG 8: Báo cáo và nhất quán dữ liệu
INSERT INTO #KetQua SELECT N'8 Báo cáo', N'TonKho khớp số dư cuối của sổ GiaoDichTonKho',
    CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.vw_KiemTraNhatQuanTon) THEN N'DAT' ELSE N'SAI' END,
    CONCAT((SELECT COUNT(*) FROM dbo.vw_KiemTraNhatQuanTon), N' dòng lệch');
INSERT INTO #KetQua SELECT N'8 Báo cáo', N'Mọi hóa đơn đã chốt có TongTien = SUM(ThanhTien) (BR05)',
    CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.HoaDon h
                          WHERE h.TongTien <> ISNULL((SELECT SUM(ThanhTien) FROM dbo.ChiTietHoaDon c WHERE c.MaHoaDon = h.MaHoaDon), 0))
         THEN N'DAT' ELSE N'SAI' END, NULL;
INSERT INTO #KetQua SELECT N'8 Báo cáo', N'Các view báo cáo đều đọc được',
    CASE WHEN (SELECT COUNT(*) FROM dbo.vw_DoanhThuNgay) > 0 AND (SELECT COUNT(*) FROM dbo.vw_TongHopChiNhanh) > 0
          AND (SELECT COUNT(*) FROM dbo.vw_GiaTriTon) > 0 AND (SELECT COUNT(*) FROM dbo.vw_NhapXuatTon_Thang) > 0
          AND (SELECT COUNT(*) FROM dbo.vw_NguoiDungTaiKhoan) > 0
          AND (SELECT COUNT(*) FROM dbo.vw_CanhBaoSapHet) >= 0 AND (SELECT COUNT(*) FROM dbo.vw_HangChamLuanChuyen) >= 0
          AND (SELECT COUNT(*) FROM dbo.vw_PhieuChoDuyet) >= 0 THEN N'DAT' ELSE N'SAI' END, NULL;
GO

-- ============================================================================ LUỒNG 9: Phân quyền (BR09, BR12)
DECLARE @Kho NVARCHAR(10), @BanHang INT, @QLCN INT;
SELECT @Kho = Kho, @BanHang = BanHang, @QLCN = QLCN FROM #C;

EXEC dbo.usp_PhienLamViec_Dat @BanHang;
INSERT INTO #KetQua SELECT N'9 Phân quyền', N'NV bán hàng chỉ thấy tồn kho được phân công (BR09)',
    CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.vw_TonKho_PhamVi v
                          WHERE NOT EXISTS (SELECT 1 FROM dbo.PhanCongKho pc WHERE pc.MaNV = @BanHang AND pc.MaKho = v.MaKho))
          AND EXISTS (SELECT 1 FROM dbo.vw_TonKho_PhamVi) THEN N'DAT' ELSE N'SAI' END, NULL;
EXEC dbo.usp_PhienLamViec_Dat @QLCN;
INSERT INTO #KetQua SELECT N'9 Phân quyền', N'QL chi nhánh thấy đủ các kho của chi nhánh mình',
    CASE WHEN (SELECT COUNT(DISTINCT MaKho) FROM dbo.vw_TonKho_PhamVi)
            = (SELECT COUNT(*) FROM dbo.Kho k JOIN dbo.NhanVien nv ON nv.MaChiNhanh = k.MaChiNhanh
               WHERE nv.MaNV = @QLCN AND EXISTS (SELECT 1 FROM dbo.TonKho t WHERE t.MaKho = k.MaKho)) THEN N'DAT' ELSE N'SAI' END, NULL;
EXEC dbo.usp_PhienLamViec_Dat NULL;
INSERT INTO #KetQua SELECT N'9 Phân quyền', N'Chưa đặt phiên làm việc thì view phạm vi rỗng',
    CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.vw_TonKho_PhamVi) THEN N'DAT' ELSE N'SAI' END, NULL;

-- dt02_app (ứng dụng): đọc được, gọi thủ tục được, nhưng không ghi thẳng tồn kho / gọi thẳng lõi tồn kho
IF DATABASE_PRINCIPAL_ID(N'dt02_app') IS NOT NULL
BEGIN
    EXECUTE AS USER = N'dt02_app';
    BEGIN TRY
        UPDATE dbo.TonKho SET SoLuongTon = 0 WHERE MaKho = @Kho;
        REVERT;
        INSERT INTO #KetQua VALUES (N'9 Phân quyền', N'dt02_app bị DENY ghi trực tiếp TonKho (BR12)', N'SAI', N'Không báo lỗi');
    END TRY BEGIN CATCH
        REVERT;
        INSERT INTO #KetQua VALUES (N'9 Phân quyền', N'dt02_app bị DENY ghi trực tiếp TonKho (BR12)', CASE WHEN ERROR_NUMBER() = 229 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
    END CATCH;

    EXECUTE AS USER = N'dt02_app';
    BEGIN TRY
        EXEC dbo.usp_BienDongTon N'X', @Kho, 1, N'NHAP', NULL, NULL;
        REVERT;
        INSERT INTO #KetQua VALUES (N'9 Phân quyền', N'dt02_app không gọi thẳng usp_BienDongTon', N'SAI', N'Không báo lỗi');
    END TRY BEGIN CATCH
        REVERT;
        INSERT INTO #KetQua VALUES (N'9 Phân quyền', N'dt02_app không gọi thẳng usp_BienDongTon', CASE WHEN ERROR_NUMBER() = 229 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
    END CATCH;

    -- Ownership chaining: dt02_app gọi thủ tục nghiệp vụ thì thủ tục vẫn ghi được TonKho
    DECLARE @PN INT, @NVKho INT, @QLKho INT, @SP1 NVARCHAR(30), @Ton DECIMAL(18,3);
    SELECT @NVKho = NVKho, @QLKho = QLKho, @SP1 = SP1 FROM #C;
    SELECT @Ton = SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP1;
    EXECUTE AS USER = N'dt02_app';
    BEGIN TRY
        EXEC dbo.usp_PhieuNhap_Tao @Kho, N'NCC01', @NVKho, @PN OUTPUT;
        INSERT INTO dbo.ChiTietPhieuNhap (MaPhieuNhap, MaSP, SoLuong, DonGiaNhap) VALUES (@PN, @SP1, 4, 10000);
        EXEC dbo.usp_PhieuNhap_GuiDuyet @PN;
        EXEC dbo.usp_PhieuNhap_Duyet @PN, @QLKho;
        REVERT;
        INSERT INTO #KetQua SELECT N'9 Phân quyền', N'dt02_app làm nghiệp vụ nhập kho qua thủ tục được (ownership chaining)',
            CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = @Kho AND MaSP = @SP1) = @Ton + 4 THEN N'DAT' ELSE N'SAI' END, NULL;
    END TRY BEGIN CATCH
        REVERT;
        INSERT INTO #KetQua VALUES (N'9 Phân quyền', N'dt02_app làm nghiệp vụ nhập kho qua thủ tục được (ownership chaining)', N'SAI', ERROR_MESSAGE());
    END CATCH;
END
ELSE
    INSERT INTO #KetQua VALUES (N'9 Phân quyền', N'Có user dt02_app', N'SAI', N'Chưa chạy database/security/roles_permissions.sql');

IF DATABASE_PRINCIPAL_ID(N'u_banhang') IS NOT NULL
BEGIN
    EXECUTE AS USER = N'u_banhang';
    BEGIN TRY
        DECLARE @x INT = (SELECT TOP (1) 1 FROM dbo.NhatKyKiemToan);
        REVERT;
        INSERT INTO #KetQua VALUES (N'9 Phân quyền', N'Role NV bán hàng không đọc nhật ký kiểm toán', N'SAI', N'Không báo lỗi');
    END TRY BEGIN CATCH
        REVERT;
        INSERT INTO #KetQua VALUES (N'9 Phân quyền', N'Role NV bán hàng không đọc nhật ký kiểm toán', CASE WHEN ERROR_NUMBER() = 229 THEN N'DAT' ELSE N'SAI' END, ERROR_MESSAGE());
    END CATCH;
END;
EXEC sys.sp_set_session_context @key = N'MaNV', @value = NULL;
GO

-- ============================================================================ TỔNG HỢP
SELECT STT, Luong, KiemTra, KetQua, ChiTiet FROM #KetQua ORDER BY STT;
DECLARE @Dat INT = (SELECT COUNT(*) FROM #KetQua WHERE KetQua = N'DAT'),
        @Sai INT = (SELECT COUNT(*) FROM #KetQua WHERE KetQua <> N'DAT');
PRINT CONCAT(N'KẾT QUẢ: ', @Dat, N' đạt, ', @Sai, N' sai.');
IF @Sai > 0 THROW 59998, N'Có kiểm thử SAI, xem bảng kết quả ở trên.', 1;
GO
