-- ============================================================================
-- tests/database/test_inventory.sql  |  DT02 - Kiểm thử nghiệp vụ, phân quyền, tồn kho  |  Lê Trung Phúc
--
-- Chạy sau khi Flyway đã chạy V1 (cấu trúc) + seed của nhóm + database/programmability,
-- và đã chạy database/security/roles_permissions.sql lần 2:
--   sqlcmd -S localhost -E -C -I -f 65001 -b -d DT02 -i tests\database\test_inventory.sql
--
-- Cách kiểm thử (khớp với cách ứng dụng chạy thật):
--   * Mọi thao tác nghiệp vụ chạy bằng user dt02_app (EXECUTE AS USER), tức là chỉ với quyền tối thiểu
--     của role r_UngDung; trước mỗi thao tác gọi usp_PhienLamViec_Dat bằng TÊN ĐĂNG NHẬP trong seed
--     (admin, cn01.ql, kho01.ql, kho01.nv, bh01.nv, cn02.ql, kho02.ql, kho02.nv, bh02.nv).
--   * Mã kho, sản phẩm, nhà cung cấp, trạng thái đúng như seed: KHO01..KHO06, SP001..SP020, SP_DEMO, NCC01.
--     kho01.ql quản lý KHO01 + KHO02 (chi nhánh CN01); kho02.ql quản lý KHO03 + KHO04 (CN02).
--   * Mỗi kiểm tra so sánh với một KẾT QUẢ CỤ THỂ (mã lỗi, số lượng tồn, người ghi nhật ký...).
--     Cuối file in bảng tổng hợp và THROW nếu có dòng SAI, nên sqlcmd -b trả mã thoát khác 0.
-- Lưu ý: kiểm thử TẠO dữ liệu thật (phiếu, hóa đơn...). Chỉ chạy trên CSDL phát triển.
--        Giá bán, mật khẩu, trạng thái tài khoản bị đổi trong lúc test được trả lại như cũ ở cuối file.
-- ============================================================================
SET NOCOUNT ON;
SET XACT_ABORT OFF;
GO
IF OBJECT_ID(N'tempdb..#KetQua') IS NOT NULL DROP TABLE #KetQua;
CREATE TABLE #KetQua (STT INT IDENTITY(1,1), Luong NVARCHAR(20), KiemTra NVARCHAR(200), KetQua NVARCHAR(4), ChiTiet NVARCHAR(400));
GO
-- Chạy một câu lệnh với quyền dt02_app và người đăng nhập @Ten. @Ma: tham số OUTPUT dùng được trong @Sql.
CREATE PROCEDURE #Chay
    @Ten NVARCHAR(50), @Sql NVARCHAR(MAX),
    @Ma INT = NULL OUTPUT, @Loi INT = NULL OUTPUT, @Msg NVARCHAR(2048) = NULL OUTPUT
AS
BEGIN
    SELECT @Loi = 0, @Msg = NULL;
    EXECUTE AS USER = N'dt02_app';
    BEGIN TRY
        EXEC dbo.usp_PhienLamViec_Dat @Ten;
        EXEC sys.sp_executesql @Sql, N'@Ma INT OUTPUT', @Ma OUTPUT;
    END TRY
    BEGIN CATCH
        SELECT @Loi = ERROR_NUMBER(), @Msg = ERROR_MESSAGE();
        IF @@TRANCOUNT > 0 ROLLBACK;
    END CATCH
    REVERT;
END;
GO
CREATE PROCEDURE #Ghi @Luong NVARCHAR(20), @KiemTra NVARCHAR(200), @Dat BIT, @ChiTiet NVARCHAR(400) = NULL
AS
    INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
    VALUES (@Luong, @KiemTra, CASE WHEN @Dat = 1 THEN N'DAT' ELSE N'SAI' END, @ChiTiet);
GO
-- Kỳ vọng thao tác BỊ CHẶN với đúng mã lỗi
CREATE PROCEDURE #KyVongLoi @Luong NVARCHAR(20), @KiemTra NVARCHAR(200), @Ten NVARCHAR(50), @Sql NVARCHAR(MAX), @LoiMongDoi INT
AS
BEGIN
    DECLARE @Loi INT, @Msg NVARCHAR(2048);
    EXEC #Chay @Ten, @Sql, NULL, @Loi OUTPUT, @Msg OUTPUT;
    DECLARE @Dat BIT = CASE WHEN @Loi = @LoiMongDoi THEN 1 ELSE 0 END;
    DECLARE @CT NVARCHAR(400) = LEFT(CONCAT(@Ten, N' -> lỗi ', @Loi, N' (cần ', @LoiMongDoi, N') ', @Msg), 400);
    EXEC #Ghi @Luong, @KiemTra, @Dat, @CT;
END;
GO
-- Kỳ vọng thao tác THÀNH CÔNG
CREATE PROCEDURE #KyVongOK @Luong NVARCHAR(20), @KiemTra NVARCHAR(200), @Ten NVARCHAR(50), @Sql NVARCHAR(MAX), @Ma INT = NULL OUTPUT
AS
BEGIN
    DECLARE @Loi INT, @Msg NVARCHAR(2048);
    EXEC #Chay @Ten, @Sql, @Ma OUTPUT, @Loi OUTPUT, @Msg OUTPUT;
    DECLARE @Dat BIT = CASE WHEN @Loi = 0 THEN 1 ELSE 0 END;
    DECLARE @CT NVARCHAR(400) = LEFT(CONCAT(@Ten, N' -> ', CASE WHEN @Loi = 0 THEN N'thành công' ELSE CONCAT(N'lỗi ', @Loi, N' ', @Msg) END), 400);
    EXEC #Ghi @Luong, @KiemTra, @Dat, @CT;
END;
GO

DECLARE @Ma INT, @Loi INT, @Sql NVARCHAR(MAX), @Cau NVARCHAR(MAX), @n INT, @n2 INT, @s NVARCHAR(400),
        @d1 DECIMAL(18,3), @d2 DECIMAL(18,3), @d3 DECIMAL(18,3), @t DATETIME2(3) = SYSDATETIME();
DECLARE @PN INT, @PX INT, @PX2 INT, @DC INT, @DC2 INT, @DC3 INT, @KK INT, @HD INT, @YC INT, @YC2 INT;

-- MaNV lấy theo tên đăng nhập của seed (không gán cứng IDENTITY)
DECLARE @QLCN1 INT  = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'cn01.ql'),
        @QLK1 INT   = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'kho01.ql'),
        @NVK1 INT   = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'kho01.nv'),
        @BH1 INT    = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'bh01.nv'),
        @QLK2 INT   = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'kho02.ql'),
        @KhachLe INT = (SELECT MIN(MaKH) FROM dbo.KhachHang WHERE HoTen = N'Khách lẻ');
-- Giữ lại để trả về như cũ ở cuối file
DECLARE @HashCu NVARCHAR(255) = (SELECT MatKhauBam FROM dbo.TaiKhoan WHERE TenDangNhap = N'kho01.nv'),
        @GiaCu DECIMAL(18,2) = (SELECT GiaBan FROM dbo.GiaBan WHERE MaSP = N'SP006');

-- ============================================================ 0. Dữ liệu seed của nhóm
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'0-Seed', N'Có đủ 9 tài khoản seed dùng trong test',
       CASE WHEN CASE WHEN (SELECT COUNT(*) FROM dbo.TaiKhoan WHERE TenDangNhap IN (N'admin', N'cn01.ql', N'cn02.ql', N'kho01.ql',
               N'kho01.nv', N'bh01.nv', N'kho02.ql', N'kho02.nv', N'bh02.nv') AND TrangThai = 1) = 9 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @n = (SELECT COUNT(*) FROM dbo.Kho k WHERE (SELECT COUNT(*) FROM dbo.PhanCongKho pc
          WHERE pc.MaKho = k.MaKho AND pc.LoaiPhanCong = N'QUAN_LY') <> 1);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'0-Seed', N'Mỗi kho có đúng 1 quản lý kho',
       CASE WHEN CASE WHEN @n = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(@n AS NVARCHAR(400));
SET @n = (SELECT COUNT(*) FROM dbo.vw_KiemTraNhatQuanTon);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'0-Seed', N'TonKho khớp số dư cuối trong GiaoDichTonKho (trước test)',
       CASE WHEN CASE WHEN @n = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N' dòng lệch') AS NVARCHAR(400));
SET @n = (SELECT COUNT(*) FROM dbo.PhieuDieuChuyen p
          WHERE p.TrangThai = N'HOAN_TAT' AND (dbo.fn_LaQuanLyKho(p.NguoiDuyet, p.MaKhoXuat) = 0
                                                OR dbo.fn_LaQuanLyKho(p.NguoiXacNhan, p.MaKhoNhan) = 0));
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'0-Seed', N'Điều chuyển HOAN_TAT: NguoiDuyet là QL kho xuất, NguoiXacNhan là QL kho nhận',
       CASE WHEN CASE WHEN @n = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N' phiếu sai') AS NVARCHAR(400));

-- ============================================================ 1. Xác thực, phiên làm việc, quyền tối thiểu
EXEC #KyVongLoi N'1-XacThuc', N'Chưa gắn phiên -> thủ tục từ chối (50030)', NULL,
     N'EXEC dbo.usp_PhieuNhap_Tao N''KHO01'', N''NCC01'', @Ma OUTPUT;', 50030;
EXEC #KyVongLoi N'1-XacThuc', N'Tên đăng nhập không tồn tại -> 50020', N'khong.ton.tai', N'SELECT 1;', 50020;
EXEC #KyVongOK  N'1-XacThuc', N'Admin khóa tài khoản kho01.nv', N'admin',
     N'UPDATE dbo.TaiKhoan SET TrangThai = 0 WHERE TenDangNhap = N''kho01.nv'';';
EXEC #KyVongLoi N'1-XacThuc', N'Tài khoản bị khóa không gắn phiên được (50020)', N'kho01.nv', N'SELECT 1;', 50020;
EXEC #KyVongOK  N'1-XacThuc', N'Admin mở khóa lại kho01.nv', N'admin',
     N'UPDATE dbo.TaiKhoan SET TrangThai = 1 WHERE TenDangNhap = N''kho01.nv'';';
SET @n = (SELECT COUNT(*) FROM dbo.NhatKyKiemToan WHERE TenBang = N'dbo.TaiKhoan' AND KhoaBanGhi = N'TenDangNhap=kho01.nv'
          AND NguoiThucHien = N'admin' AND ThoiGian >= @t);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'1-XacThuc', N'Nhật ký ghi admin khóa + mở khóa (2 dòng)',
       CASE WHEN CASE WHEN @n = 2 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(@n AS NVARCHAR(400));
EXEC #KyVongLoi N'1-XacThuc', N'NV kho không khóa được tài khoản người khác (50132)', N'kho01.nv',
     N'UPDATE dbo.TaiKhoan SET TrangThai = 0 WHERE TenDangNhap = N''bh01.nv'';', 50132;
EXEC #KyVongOK  N'1-XacThuc', N'Tự đổi mật khẩu của chính mình (usp_TaiKhoan_DoiMatKhau)', N'kho01.nv',
     N'EXEC dbo.usp_TaiKhoan_DoiMatKhau N''$2a$10$abcdefghijklmnopqrstuuABCDEFGHIJKLMNOPQRSTUVWXYZ01234'';';
SET @n = (SELECT COUNT(*) FROM dbo.NhatKyKiemToan WHERE TenBang = N'dbo.TaiKhoan' AND KhoaBanGhi = N'TenDangNhap=kho01.nv'
          AND NguoiThucHien = N'kho01.nv' AND GiaTriMoi LIKE N'%DoiMatKhau%' AND GiaTriMoi NOT LIKE N'%$2a$%' AND ThoiGian >= @t);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'1-XacThuc', N'Nhật ký đổi mật khẩu đúng người, không chứa chuỗi băm',
       CASE WHEN CASE WHEN @n = 1 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(@n AS NVARCHAR(400));
EXEC #Chay N'admin', N'SELECT @Ma = COUNT(*) FROM dbo.vw_NguoiDungTaiKhoan;', @n OUTPUT;
EXEC #Chay N'cn01.ql', N'SELECT @Ma = COUNT(*) FROM dbo.vw_NguoiDungTaiKhoan;', @n2 OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'1-XacThuc', N'Danh sách tài khoản: admin thấy đủ 13, QL chi nhánh thấy 0',
       CASE WHEN CASE WHEN @n = 13 AND @n2 = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N' / ', @n2) AS NVARCHAR(400));
EXEC #KyVongLoi N'1-Quyen', N'dt02_app không SELECT thẳng bảng HoaDon (229)', N'admin',
     N'SELECT @Ma = COUNT(*) FROM dbo.HoaDon;', 229;
EXEC #KyVongLoi N'1-Quyen', N'dt02_app không đọc cột MatKhauBam (230)', N'admin',
     N'SELECT @Ma = COUNT(MatKhauBam) FROM dbo.TaiKhoan;', 230;
EXEC #KyVongLoi N'1-Quyen', N'dt02_app không ghi thẳng TonKho (229)', N'admin',
     N'UPDATE dbo.TonKho SET SoLuongTon = SoLuongTon WHERE 1 = 0;', 229;
EXEC #KyVongLoi N'1-Quyen', N'dt02_app không gọi lõi usp_BienDongTon (229)', N'admin',
     N'EXEC dbo.usp_BienDongTon N''SP001'', N''KHO01'', 1, N''NHAP'', N''X'', 1;', 229;
EXEC #KyVongOK  N'1-Quyen', N'Đăng nhập bước 1: usp_DangNhap_LayThongTin trả đúng 1 dòng', NULL,
     N'DECLARE @k TABLE (a INT, b NVARCHAR(50), c NVARCHAR(255), d INT, e NVARCHAR(150), f NVARCHAR(30), g NVARCHAR(100), h NVARCHAR(10));
       INSERT @k EXEC dbo.usp_DangNhap_LayThongTin N''kho01.ql''; SELECT @Ma = COUNT(*) FROM @k;
       IF @Ma <> 1 THROW 59000, N''Không trả 1 dòng'', 1;';
EXEC #KyVongLoi N'1-Quyen', N'NV kho không sửa được sản phẩm (50130)', N'kho01.nv',
     N'UPDATE dbo.SanPham SET TenSP = TenSP WHERE MaSP = N''SP001'';', 50130;
EXEC #KyVongOK  N'1-Quyen', N'Quản trị viên sửa được sản phẩm', N'admin',
     N'UPDATE dbo.SanPham SET TenSP = TenSP WHERE MaSP = N''SP001'';';
EXEC #KyVongLoi N'1-Quyen', N'QL chi nhánh không tự sửa phân công kho (50130)', N'cn01.ql',
     N'UPDATE dbo.PhanCongKho SET LoaiPhanCong = LoaiPhanCong WHERE MaKho = N''KHO01'';', 50130;
EXEC #KyVongLoi N'1-Quyen', N'NV kho không thêm khách hàng (50131)', N'kho01.nv',
     N'INSERT INTO dbo.KhachHang (HoTen) VALUES (N''KH test NV kho'');', 50131;
EXEC #KyVongOK  N'1-Quyen', N'NV bán hàng thêm được khách hàng', N'bh01.nv',
     N'INSERT INTO dbo.KhachHang (HoTen) VALUES (N''KH test bán hàng'');';

-- Phạm vi xem (fn_KhoDuocXem)
EXEC #Chay N'kho01.nv', N'SELECT @Ma = COUNT(DISTINCT MaKho) FROM dbo.vw_TonKhoChiTiet WHERE MaKho IN (N''KHO01'', N''KHO02'');', @n OUTPUT;
EXEC #Chay N'kho01.nv', N'SELECT @Ma = COUNT(DISTINCT MaKho) FROM dbo.vw_TonKhoChiTiet;', @n2 OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'1-PhamVi', N'NV kho chỉ thấy 2 kho được phân công (KHO01, KHO02)',
       CASE WHEN CASE WHEN @n = 2 AND @n2 = 2 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N'/', @n2) AS NVARCHAR(400));
EXEC #Chay N'kho02.ql', N'SELECT @Ma = COUNT(*) FROM dbo.vw_TonKhoChiTiet WHERE MaKho NOT IN (N''KHO03'', N''KHO04'');', @n OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'1-PhamVi', N'QL kho CN02 không thấy tồn kho của kho khác',
       CASE WHEN CASE WHEN @n = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(@n AS NVARCHAR(400));
EXEC #Chay N'cn01.ql', N'SELECT @Ma = COUNT(DISTINCT MaKho) FROM dbo.vw_TonKhoChiTiet;', @n OUTPUT;
EXEC #Chay N'admin', N'SELECT @Ma = COUNT(DISTINCT MaKho) FROM dbo.vw_TonKhoChiTiet;', @n2 OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'1-PhamVi', N'QL chi nhánh thấy 2 kho của CN01; Quản trị viên thấy 6 kho',
       CASE WHEN CASE WHEN @n = 2 AND @n2 = 6 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N' / ', @n2) AS NVARCHAR(400));
EXEC #Chay N'admin', N'SELECT @Ma = COUNT(*) FROM dbo.vw_PhieuChoDuyet;', @n OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'1-PhamVi', N'Quản trị viên không có việc duyệt chứng từ kho (vw_PhieuChoDuyet = 0)',
       CASE WHEN CASE WHEN @n = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(@n AS NVARCHAR(400));

-- ============================================================ 2. Phiếu nhập: chỉ QL kho của kho duyệt
EXEC #KyVongLoi N'2-PhieuNhap', N'NV bán hàng (dù được phân công KHO01) không lập phiếu nhập', N'bh01.nv',
     N'EXEC dbo.usp_PhieuNhap_Tao N''KHO01'', N''NCC01'', @Ma OUTPUT;', 50009;
EXEC #KyVongLoi N'2-PhieuNhap', N'NV kho CN02 không lập phiếu nhập cho KHO01', N'kho02.nv',
     N'EXEC dbo.usp_PhieuNhap_Tao N''KHO01'', N''NCC01'', @Ma OUTPUT;', 50009;
EXEC #KyVongOK  N'2-PhieuNhap', N'NV kho KHO01 lập phiếu nhập', N'kho01.nv',
     N'EXEC dbo.usp_PhieuNhap_Tao N''KHO01'', N''NCC01'', @Ma OUTPUT;', @PN OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'2-PhieuNhap', N'NguoiLap = kho01.nv lấy từ phiên (không do giao diện truyền)',
       CASE WHEN CASE WHEN (SELECT NguoiLap FROM dbo.PhieuNhap WHERE MaPhieuNhap = @PN) = @NVK1 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @Sql = REPLACE(N'EXEC dbo.usp_ChungTu_LuuChiTiet N''PN'', {PN}, N''[{"MaSP":"SP001","SoLuong":10,"DonGiaNhap":100000},{"MaSP":"SP002","SoLuong":5,"DonGiaNhap":200000}]'';', N'{PN}', @PN);
EXEC #KyVongLoi N'2-PhieuNhap', N'Người khác (QL kho) không sửa chi tiết phiếu nháp của người lập', N'kho01.ql', @Sql, 50006;
EXEC #KyVongOK  N'2-PhieuNhap', N'Người lập ghi 2 dòng chi tiết bằng JSON', N'kho01.nv', @Sql;
SET @Cau = REPLACE(N'EXEC dbo.usp_ChungTu_LuuChiTiet N''PN'', {PN}, N''[{"MaSP":"KHONG_CO","SoLuong":1,"DonGiaNhap":1}]'';', N'{PN}', @PN);
EXEC #KyVongLoi N'2-PhieuNhap', N'Sản phẩm không tồn tại bị từ chối (50032)', N'kho01.nv', @Cau, 50032;
SET @Cau = REPLACE(N'EXEC dbo.usp_PhieuNhap_GuiDuyet {PN};', N'{PN}', @PN);
EXEC #KyVongOK N'2-PhieuNhap', N'Người lập gửi duyệt', N'kho01.nv', @Cau;
SET @Sql = REPLACE(N'SELECT @Ma = COUNT(*) FROM dbo.vw_PhieuChoDuyet WHERE LoaiPhieu = N''PN'' AND MaPhieu = {PN};', N'{PN}', @PN);
EXEC #Chay N'kho01.ql', @Sql, @n OUTPUT;
EXEC #Chay N'cn01.ql', @Sql, @n2 OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'2-PhieuNhap', N'vw_PhieuChoDuyet: QL kho KHO01 thấy phiếu, QL chi nhánh không thấy',
       CASE WHEN CASE WHEN @n = 1 AND @n2 = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N'/', @n2) AS NVARCHAR(400));
SET @d1 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP001');
SET @Sql = REPLACE(N'EXEC dbo.usp_PhieuNhap_Duyet {PN}, 1;', N'{PN}', @PN);
EXEC #KyVongLoi N'2-PhieuNhap', N'QL chi nhánh KHÔNG duyệt thay QL kho (50005)', N'cn01.ql', @Sql, 50005;
EXEC #KyVongLoi N'2-PhieuNhap', N'Quản trị viên không duyệt phiếu kho (50005)', N'admin', @Sql, 50005;
EXEC #KyVongLoi N'2-PhieuNhap', N'QL kho của chi nhánh khác không duyệt (50005)', N'kho02.ql', @Sql, 50005;
EXEC #KyVongOK  N'2-PhieuNhap', N'QL kho KHO01 duyệt', N'kho01.ql', @Sql;
SET @d2 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP001');
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'2-PhieuNhap', N'Tồn SP001 tại KHO01 tăng đúng 10',
       CASE WHEN CASE WHEN @d2 - @d1 = 10 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@d1, N' -> ', @d2) AS NVARCHAR(400));
SET @s = (SELECT SoChungTu FROM dbo.PhieuNhap WHERE MaPhieuNhap = @PN);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'2-PhieuNhap', N'PhieuNhap.NguoiDuyet = kho01.ql, HOAN_TAT',
       CASE WHEN CASE WHEN EXISTS (SELECT 1 FROM dbo.PhieuNhap WHERE MaPhieuNhap = @PN AND NguoiDuyet = @QLK1 AND TrangThai = N'HOAN_TAT') THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @n = (SELECT COUNT(*) FROM dbo.GiaoDichTonKho WHERE MaChungTu = @s AND LoaiGiaoDich = N'NHAP' AND NguoiThucHien = @QLK1);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'2-PhieuNhap', N'Sổ tồn kho có 2 dòng NHAP do kho01.ql thực hiện',
       CASE WHEN CASE WHEN @n = 2 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(@n AS NVARCHAR(400));
SET @n = (SELECT COUNT(*) FROM dbo.NhatKyKiemToan WHERE KhoaBanGhi = N'SoChungTu=' + @s AND HanhDong = N'DUYET' AND NguoiThucHien = N'kho01.ql');
SET @n2 = (SELECT COUNT(*) FROM dbo.NhatKyKiemToan WHERE KhoaBanGhi = N'SoChungTu=' + @s AND HanhDong = N'UPDATE' AND NguoiThucHien = N'kho01.nv');
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'2-PhieuNhap', N'Nhật ký: gửi duyệt ghi kho01.nv, duyệt ghi kho01.ql',
       CASE WHEN CASE WHEN @n = 1 AND @n2 = 1 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n2, N'/', @n) AS NVARCHAR(400));
EXEC #KyVongLoi N'2-PhieuNhap', N'Duyệt lần hai bị chặn (50003)', N'kho01.ql', @Sql, 50003;
SET @Cau = REPLACE(N'EXEC dbo.usp_ChungTu_LuuChiTiet N''PN'', {PN}, N''[{"MaSP":"SP001","SoLuong":99,"DonGiaNhap":1}]'';', N'{PN}', @PN);
EXEC #KyVongLoi N'2-PhieuNhap', N'Sửa chi tiết phiếu đã duyệt bị chặn (50003)', N'kho01.nv', @Cau, 50003;

-- ============================================================ 3. Phiếu xuất: BR01 không âm kho, BR13
EXEC #KyVongLoi N'3-PhieuXuat', N'HUY_HONG không được ghi MaNCC (50011)', N'kho01.nv',
     N'EXEC dbo.usp_PhieuXuat_Tao N''KHO01'', N''HUY_HONG'', N''NCC01'', @Ma OUTPUT;', 50011;
SET @d1 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP003');
EXEC #KyVongOK  N'3-PhieuXuat', N'Lập phiếu xuất hao hụt vượt tồn', N'kho01.nv',
     N'EXEC dbo.usp_PhieuXuat_Tao N''KHO01'', N''HAO_HUT'', NULL, @Ma OUTPUT;', @PX OUTPUT;
SET @Sql = CONCAT(N'EXEC dbo.usp_ChungTu_LuuChiTiet N''PX'', ', @PX, N', N''[{"MaSP":"SP003","SoLuong":', CAST(@d1 + 1 AS NVARCHAR(30)),
                  N'}]''; EXEC dbo.usp_PhieuXuat_GuiDuyet ', @PX, N';');
EXEC #KyVongOK  N'3-PhieuXuat', N'Ghi chi tiết + gửi duyệt', N'kho01.nv', @Sql;
SET @Cau = CONCAT(N'EXEC dbo.usp_PhieuXuat_Duyet ', @PX, N', 1;');
EXEC #KyVongLoi N'3-PhieuXuat', N'Duyệt xuất vượt tồn bị chặn BR01 (50001)', N'kho01.ql', @Cau, 50001;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'3-PhieuXuat', N'Sau lỗi BR01: tồn SP003 không đổi, phiếu vẫn CHO_DUYET',
       CASE WHEN CASE WHEN (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP003') = @d1
           AND (SELECT TrangThai FROM dbo.PhieuXuat WHERE MaPhieuXuat = @PX) = N'CHO_DUYET' THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @Cau = CONCAT(N'EXEC dbo.usp_PhieuXuat_Duyet ', @PX, N', 0;');
EXEC #KyVongOK N'3-PhieuXuat', N'QL kho từ chối phiếu', N'kho01.ql', @Cau;
SET @s = (SELECT SoChungTu FROM dbo.PhieuXuat WHERE MaPhieuXuat = @PX);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'3-PhieuXuat', N'Nhật ký TU_CHOI ghi kho01.ql',
       CASE WHEN CASE WHEN EXISTS (SELECT 1 FROM dbo.NhatKyKiemToan WHERE KhoaBanGhi = N'SoChungTu=' + @s AND HanhDong = N'TU_CHOI' AND NguoiThucHien = N'kho01.ql') THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @d1 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP004');
EXEC #KyVongOK  N'3-PhieuXuat', N'Phiếu xuất hủy hỏng 1 cái SP004: lập, ghi, gửi', N'kho01.nv',
     N'EXEC dbo.usp_PhieuXuat_Tao N''KHO01'', N''HUY_HONG'', NULL, @Ma OUTPUT;
       DECLARE @j NVARCHAR(100) = N''[{"MaSP":"SP004","SoLuong":1}]'';
       EXEC dbo.usp_ChungTu_LuuChiTiet N''PX'', @Ma, @j; EXEC dbo.usp_PhieuXuat_GuiDuyet @Ma;', @PX2 OUTPUT;
SET @Cau = CONCAT(N'EXEC dbo.usp_PhieuXuat_Duyet ', @PX2, N', 1;');
EXEC #KyVongOK N'3-PhieuXuat', N'QL kho duyệt phiếu xuất', N'kho01.ql', @Cau;
SET @d2 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP004');
SET @s = (SELECT SoChungTu FROM dbo.PhieuXuat WHERE MaPhieuXuat = @PX2);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'3-PhieuXuat', N'Tồn SP004 giảm đúng 1, sổ ghi XUAT_KHAC -1',
       CASE WHEN CASE WHEN @d1 - @d2 = 1 AND EXISTS (SELECT 1 FROM dbo.GiaoDichTonKho WHERE MaChungTu = @s AND LoaiGiaoDich = N'XUAT_KHAC' AND SoLuongThayDoi = -1)
          THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@d1, N' -> ', @d2) AS NVARCHAR(400));
EXEC #KyVongLoi N'3-PhieuXuat', N'BR13: QL kho tự lập rồi tự duyệt bị chặn (50004)', N'kho01.ql',
     N'DECLARE @p INT; EXEC dbo.usp_PhieuXuat_Tao N''KHO01'', N''HAO_HUT'', NULL, @p OUTPUT;
       DECLARE @j NVARCHAR(100) = N''[{"MaSP":"SP004","SoLuong":1}]'';
       EXEC dbo.usp_ChungTu_LuuChiTiet N''PX'', @p, @j; EXEC dbo.usp_PhieuXuat_GuiDuyet @p;
       EXEC dbo.usp_PhieuXuat_Duyet @p, 1;', 50004;

-- ============================================================ 4. Điều chuyển khác chi nhánh KHO01 (CN01) -> KHO03 (CN02)
EXEC #KyVongLoi N'4-DieuChuyen', N'NV kho của kho nhận không lập phiếu từ kho xuất (50009)', N'kho02.nv',
     N'EXEC dbo.usp_DieuChuyen_Tao N''KHO01'', N''KHO03'', @Ma OUTPUT;', 50009;
EXEC #KyVongOK  N'4-DieuChuyen', N'NV kho KHO01 lập phiếu, ghi SP005 x 4, gửi duyệt', N'kho01.nv',
     N'EXEC dbo.usp_DieuChuyen_Tao N''KHO01'', N''KHO03'', @Ma OUTPUT;
       DECLARE @j NVARCHAR(100) = N''[{"MaSP":"SP005","SoLuong":4}]'';
       EXEC dbo.usp_ChungTu_LuuChiTiet N''DC'', @Ma, @j; EXEC dbo.usp_DieuChuyen_GuiDuyet @Ma;', @DC OUTPUT;
SET @Sql = CONCAT(N'SELECT @Ma = COUNT(*) FROM dbo.vw_PhieuChoDuyet WHERE LoaiPhieu = N''DC'' AND MaPhieu = ', @DC, N' AND ViecCanLam = N''DUYET'';');
EXEC #Chay N'kho01.ql', @Sql, @n OUTPUT;
EXEC #Chay N'kho02.ql', @Sql, @n2 OUTPUT;
EXEC #Chay N'cn01.ql', @Sql, @Ma OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'4-DieuChuyen', N'Chờ duyệt: chỉ QL kho XUẤT thấy (QL kho nhận, QL chi nhánh không thấy)',
       CASE WHEN CASE WHEN @n = 1 AND @n2 = 0 AND @Ma = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N'/', @n2, N'/', @Ma) AS NVARCHAR(400));
SET @Sql = CONCAT(N'EXEC dbo.usp_DieuChuyen_Duyet ', @DC, N', 1;');
EXEC #KyVongLoi N'4-DieuChuyen', N'QL chi nhánh kho xuất KHÔNG duyệt thay (50005)', N'cn01.ql', @Sql, 50005;
EXEC #KyVongLoi N'4-DieuChuyen', N'QL chi nhánh kho nhận không duyệt (50005)', N'cn02.ql', @Sql, 50005;
EXEC #KyVongLoi N'4-DieuChuyen', N'QL kho NHẬN không duyệt (50005)', N'kho02.ql', @Sql, 50005;
EXEC #KyVongOK  N'4-DieuChuyen', N'QL kho XUẤT duyệt', N'kho01.ql', @Sql;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'4-DieuChuyen', N'Trạng thái DA_DUYET, NguoiDuyet = kho01.ql',
       CASE WHEN CASE WHEN EXISTS (SELECT 1 FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @DC AND TrangThai = N'DA_DUYET' AND NguoiDuyet = @QLK1) THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @d1 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP005');
SET @d3 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO03' AND MaSP = N'SP005');
SET @Sql = CONCAT(N'EXEC dbo.usp_DieuChuyen_XuatHang ', @DC, N';');
EXEC #KyVongLoi N'4-DieuChuyen', N'NV kho của kho nhận không xuất hàng (50009)', N'kho02.nv', @Sql, 50009;
EXEC #KyVongLoi N'4-DieuChuyen', N'NV bán hàng của kho xuất không xuất hàng (50009)', N'bh01.nv', @Sql, 50009;
EXEC #KyVongOK  N'4-DieuChuyen', N'NV kho của kho xuất xuất hàng', N'kho01.nv', @Sql;
SET @d2 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP005');
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'4-DieuChuyen', N'Kho xuất giảm đúng 4, phiếu DANG_VAN_CHUYEN',
       CASE WHEN CASE WHEN @d1 - @d2 = 4 AND (SELECT TrangThai FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @DC) = N'DANG_VAN_CHUYEN' THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@d1, N' -> ', @d2) AS NVARCHAR(400));
SET @Sql = CONCAT(N'SELECT @Ma = COUNT(*) FROM dbo.vw_PhieuChoDuyet WHERE MaPhieu = ', @DC, N' AND ViecCanLam = N''XAC_NHAN_NHAN'';');
EXEC #Chay N'kho02.ql', @Sql, @n OUTPUT;
EXEC #Chay N'kho01.ql', @Sql, @n2 OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'4-DieuChuyen', N'Chờ nhận: chỉ QL kho NHẬN thấy việc XAC_NHAN_NHAN',
       CASE WHEN CASE WHEN @n = 1 AND @n2 = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N'/', @n2) AS NVARCHAR(400));
SET @Sql = CONCAT(N'EXEC dbo.usp_DieuChuyen_NhanHang ', @DC, N';');
EXEC #KyVongLoi N'4-DieuChuyen', N'NV kho của kho nhận không xác nhận nhận (50005)', N'kho02.nv', @Sql, 50005;
EXEC #KyVongLoi N'4-DieuChuyen', N'QL kho xuất không xác nhận nhận thay (50005)', N'kho01.ql', @Sql, 50005;
EXEC #KyVongLoi N'4-DieuChuyen', N'QL chi nhánh kho nhận không xác nhận thay (50005)', N'cn02.ql', @Sql, 50005;
SET @Cau = CONCAT(N'EXEC dbo.usp_DieuChuyen_NhanHang ', @DC, N', N''[{"MaSP":"SP005","SoLuongNhan":3}]'';');
EXEC #KyVongLoi N'4-DieuChuyen', N'Nhận thiếu không ghi lý do bị chặn (50012)', N'kho02.ql', @Cau, 50012;
SET @Cau = CONCAT(N'EXEC dbo.usp_DieuChuyen_NhanHang ', @DC, N', N''[{"MaSP":"SP005","SoLuongNhan":2,"LyDoChenhLech":"Lần 1"},{"MaSP":"SP005","SoLuongNhan":2,"LyDoChenhLech":"Lần 2"}]'';');
EXEC #KyVongLoi N'4-DieuChuyen', N'Nhận hàng trùng MaSP trong JSON bị chặn (50031)', N'kho02.ql', @Cau, 50031;
SET @Cau = CONCAT(N'EXEC dbo.usp_DieuChuyen_NhanHang ', @DC, N', N''[{"MaSP":"SP005","SoLuongNhan":5}]'';');
EXEC #KyVongLoi N'4-DieuChuyen', N'Số lượng nhận vượt số lượng xuất bị chặn (50025)', N'kho02.ql', @Cau, 50025;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'4-DieuChuyen', N'Sau lỗi 50012: kho nhận chưa cộng, phiếu vẫn DANG_VAN_CHUYEN',
       CASE WHEN CASE WHEN ISNULL((SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO03' AND MaSP = N'SP005'), 0) = ISNULL(@d3, 0)
           AND (SELECT TrangThai FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @DC) = N'DANG_VAN_CHUYEN' THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @Cau = CONCAT(N'EXEC dbo.usp_DieuChuyen_NhanHang ', @DC, N', N''[{"MaSP":"SP005","SoLuongNhan":3,"LyDoChenhLech":"Vỡ 1 cái"}]'';');
EXEC #KyVongOK N'4-DieuChuyen', N'QL kho NHẬN xác nhận nhận 3/4 có lý do', N'kho02.ql', @Cau;
SET @d2 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO03' AND MaSP = N'SP005');
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'4-DieuChuyen', N'Kho nhận tăng đúng 3; HOAN_TAT; NguoiXacNhan = kho02.ql',
       CASE WHEN CASE WHEN @d2 - ISNULL(@d3, 0) = 3
           AND EXISTS (SELECT 1 FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @DC AND TrangThai = N'HOAN_TAT' AND NguoiXacNhan = @QLK2) THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@d3, N' -> ', @d2) AS NVARCHAR(400));
SET @s = (SELECT SoChungTu FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @DC);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'4-DieuChuyen', N'Sổ tồn ở cả hai kho: RA -4 tại KHO01 (kho01.nv), VÀO +3 tại KHO03 (kho02.ql)',
       CASE WHEN CASE WHEN EXISTS (SELECT 1 FROM dbo.GiaoDichTonKho WHERE MaChungTu = @s AND MaKho = N'KHO01' AND LoaiGiaoDich = N'DIEU_CHUYEN_RA' AND SoLuongThayDoi = -4 AND NguoiThucHien = @NVK1)
           AND EXISTS (SELECT 1 FROM dbo.GiaoDichTonKho WHERE MaChungTu = @s AND MaKho = N'KHO03' AND LoaiGiaoDich = N'DIEU_CHUYEN_VAO' AND SoLuongThayDoi = 3 AND NguoiThucHien = @QLK2)
          THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @n = (SELECT COUNT(*) FROM dbo.NhatKyKiemToan WHERE KhoaBanGhi = N'SoChungTu=' + @s
          AND (   (HanhDong = N'UPDATE' AND NguoiThucHien = N'kho01.nv' AND GiaTriMoi LIKE N'{"TrangThai":"CHO_DUYET"%')
               OR (HanhDong = N'DUYET'  AND NguoiThucHien = N'kho01.ql' AND GiaTriMoi LIKE N'{"TrangThai":"DA_DUYET"%')
               OR (HanhDong = N'UPDATE' AND NguoiThucHien = N'kho01.nv' AND GiaTriMoi LIKE N'{"TrangThai":"DANG_VAN_CHUYEN"%')
               OR (HanhDong = N'DUYET'  AND NguoiThucHien = N'kho02.ql' AND GiaTriMoi LIKE N'{"TrangThai":"HOAN_TAT"%')));
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'4-DieuChuyen', N'Nhật ký 4 bước đúng người: gửi, duyệt (QL xuất), xuất, nhận (QL nhận)',
       CASE WHEN CASE WHEN @n = 4 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(@n AS NVARCHAR(400));

-- ============================================================ 5. Điều chuyển cùng chi nhánh KHO01 -> KHO02, hủy chứng từ
EXEC #KyVongOK  N'5-DC_Huy', N'Lập và gửi duyệt phiếu KHO01 -> KHO02', N'kho01.nv',
     N'EXEC dbo.usp_DieuChuyen_Tao N''KHO01'', N''KHO02'', @Ma OUTPUT;
       DECLARE @j NVARCHAR(100) = N''[{"MaSP":"SP009","SoLuong":2}]'';
       EXEC dbo.usp_ChungTu_LuuChiTiet N''DC'', @Ma, @j; EXEC dbo.usp_DieuChuyen_GuiDuyet @Ma;', @DC2 OUTPUT;
SET @Sql = CONCAT(N'EXEC dbo.usp_ChungTu_Huy N''DC'', ', @DC2, N';');
EXEC #KyVongLoi N'5-DC_Huy', N'QL chi nhánh không hủy thay (50005)', N'cn01.ql', @Sql, 50005;
EXEC #KyVongLoi N'5-DC_Huy', N'NV kho khác chi nhánh không hủy (50005)', N'kho02.nv', @Sql, 50005;
EXEC #KyVongOK  N'5-DC_Huy', N'Người lập hủy phiếu', N'kho01.nv', @Sql;
SET @s = (SELECT SoChungTu FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @DC2);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'5-DC_Huy', N'Trạng thái HUY, nhật ký HUY ghi kho01.nv',
       CASE WHEN CASE WHEN (SELECT TrangThai FROM dbo.PhieuDieuChuyen WHERE MaPhieuDC = @DC2) = N'HUY'
           AND EXISTS (SELECT 1 FROM dbo.NhatKyKiemToan WHERE KhoaBanGhi = N'SoChungTu=' + @s AND HanhDong = N'HUY' AND NguoiThucHien = N'kho01.nv')
          THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
EXEC #KyVongOK  N'5-DC_Huy', N'Phiếu thứ hai: lập, gửi (kho01.nv)', N'kho01.nv',
     N'EXEC dbo.usp_DieuChuyen_Tao N''KHO01'', N''KHO02'', @Ma OUTPUT;
       DECLARE @j NVARCHAR(100) = N''[{"MaSP":"SP009","SoLuong":2}]'';
       EXEC dbo.usp_ChungTu_LuuChiTiet N''DC'', @Ma, @j; EXEC dbo.usp_DieuChuyen_GuiDuyet @Ma;', @DC3 OUTPUT;
SET @Cau = CONCAT(N'EXEC dbo.usp_DieuChuyen_Duyet ', @DC3, N', 1;');
EXEC #KyVongOK N'5-DC_Huy', N'QL kho xuất duyệt', N'kho01.ql', @Cau;
SET @Cau = CONCAT(N'EXEC dbo.usp_DieuChuyen_XuatHang ', @DC3, N';');
EXEC #KyVongOK N'5-DC_Huy', N'NV kho KHO01 xuất hàng', N'kho01.nv', @Cau;
SET @Cau = CONCAT(N'EXEC dbo.usp_ChungTu_Huy N''DC'', ', @DC3, N';');
EXEC #KyVongLoi N'5-DC_Huy', N'Đã xuất hàng thì không hủy được (50003)', N'kho01.ql', @Cau, 50003;
SET @Cau = CONCAT(N'EXEC dbo.usp_DieuChuyen_NhanHang ', @DC3, N';');
EXEC #KyVongOK N'5-DC_Huy', N'QL kho của KHO02 (kho01.ql) nhận đủ', N'kho01.ql', @Cau;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'5-DC_Huy', N'Nhận đủ: SoLuongNhan = SoLuongXuat, ChenhLech = 0',
       CASE WHEN CASE WHEN EXISTS (SELECT 1 FROM dbo.ChiTietDieuChuyen WHERE MaPhieuDC = @DC3 AND SoLuongNhan = 2 AND ChenhLech = 0) THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));

-- ============================================================ 6. Kiểm kê KHO02
EXEC #KyVongOK  N'6-KiemKe', N'NV kho lập phiếu kiểm kê KHO02 (chụp tồn sổ)', N'kho01.nv',
     N'EXEC dbo.usp_KiemKe_Tao N''KHO02'', @Ma OUTPUT;', @KK OUTPUT;
SET @d1 = (SELECT SoLuongSo FROM dbo.ChiTietKiemKe WHERE MaPhieuKK = @KK AND MaSP = N'SP001');
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'6-KiemKe', N'Tồn sổ chụp đúng TonKho hiện tại',
       CASE WHEN CASE WHEN @d1 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO02' AND MaSP = N'SP001') THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
-- Đếm thực tế: SP001 thiếu 2, các sản phẩm khác đủ
SET @s = (SELECT ct.MaSP, CASE WHEN ct.MaSP = N'SP001' THEN ct.SoLuongSo - 2 ELSE ct.SoLuongSo END AS SoLuongThucTe
          FROM dbo.ChiTietKiemKe ct WHERE ct.MaPhieuKK = @KK FOR JSON PATH);
SET @Sql = (SELECT ct.MaSP, CASE WHEN ct.MaSP = N'SP001' THEN ct.SoLuongSo - 2 ELSE ct.SoLuongSo END AS SoLuongThucTe
            FROM dbo.ChiTietKiemKe ct WHERE ct.MaPhieuKK = @KK FOR JSON PATH);
SET @Cau = CONCAT(N'EXEC dbo.usp_ChungTu_LuuChiTiet N''KK'', ', @KK, N', N''', @Sql, N''';');
EXEC #KyVongLoi N'6-KiemKe', N'NV bán hàng không ghi số kiểm kê (50009)', N'bh01.nv', @Cau, 50009;
SET @Cau = CONCAT(N'EXEC dbo.usp_ChungTu_LuuChiTiet N''KK'', ', @KK, N', N''', @Sql, N'''; EXEC dbo.usp_KiemKe_GuiDuyet ', @KK, N';');
EXEC #KyVongOK N'6-KiemKe', N'NV kho ghi số thực tế và gửi duyệt', N'kho01.nv', @Cau;
SET @Sql = CONCAT(N'EXEC dbo.usp_KiemKe_Duyet ', @KK, N', 1;');
EXEC #KyVongLoi N'6-KiemKe', N'QL chi nhánh không duyệt kiểm kê (50005)', N'cn01.ql', @Sql, 50005;
EXEC #KyVongOK  N'6-KiemKe', N'QL kho duyệt kiểm kê', N'kho01.ql', @Sql;
SET @d2 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO02' AND MaSP = N'SP001');
SET @s = (SELECT SoChungTu FROM dbo.PhieuKiemKe WHERE MaPhieuKK = @KK);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'6-KiemKe', N'Tồn SP001 KHO02 giảm đúng 2; sổ chỉ có 1 dòng KIEM_KE (-2)',
       CASE WHEN CASE WHEN @d1 - @d2 = 2 AND (SELECT COUNT(*) FROM dbo.GiaoDichTonKho WHERE MaChungTu = @s) = 1
           AND EXISTS (SELECT 1 FROM dbo.GiaoDichTonKho WHERE MaChungTu = @s AND LoaiGiaoDich = N'KIEM_KE' AND SoLuongThayDoi = -2)
          THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@d1, N' -> ', @d2) AS NVARCHAR(400));

-- ============================================================ 7. Bán hàng KHO01
SET @Cau = CONCAT(N'EXEC dbo.usp_HoaDon_Tao N''KHO01'', ', @KhachLe, N', @Ma OUTPUT;');
EXEC #KyVongLoi N'7-BanHang', N'NV kho không lập hóa đơn (50009)', N'kho01.nv', @Cau, 50009;
SET @Cau = CONCAT(N'EXEC dbo.usp_HoaDon_Tao N''KHO03'', ', @KhachLe, N', @Ma OUTPUT;');
EXEC #KyVongLoi N'7-BanHang', N'NV bán hàng CN01 không lập hóa đơn ở KHO03 (50009)', N'bh01.nv', @Cau, 50009;
SET @Cau = CONCAT(N'EXEC dbo.usp_HoaDon_Tao N''KHO01'', ', @KhachLe, N', @Ma OUTPUT;
       EXEC dbo.usp_HoaDon_ThemSanPham @Ma, N''SP006'', 1; EXEC dbo.usp_HoaDon_ThemSanPham @Ma, N''SP006'', 1;
       EXEC dbo.usp_HoaDon_ThemSanPham @Ma, N''SP007'', 1;');
EXEC #KyVongOK N'7-BanHang', N'NV bán hàng KHO01 lập hóa đơn, thêm SP006 x2 (2 lần) và SP007 x1', N'bh01.nv', @Cau, @HD OUTPUT;
SET @Cau = CONCAT(N'EXEC dbo.usp_HoaDon_ThemSanPham ', @HD, N', N''SP006'', 1;');
EXEC #KyVongLoi N'7-BanHang', N'Người khác không sửa hóa đơn của bh01.nv (50006)', N'bh02.nv', @Cau, 50006;
SET @Cau = CONCAT(N'EXEC dbo.usp_HoaDon_ThemSanPham ', @HD, N', N''SP_DEMO'', 5;');
EXEC #KyVongLoi N'7-BanHang', N'Thêm vượt tồn bị chặn sớm (50001)', N'bh01.nv', @Cau, 50001;
EXEC #KyVongLoi N'7-BanHang', N'QL chi nhánh không đổi giá bán (50120)', N'cn01.ql',
     N'EXEC dbo.usp_GiaBan_CapNhat N''SP006'', 1000;', 50120;
SET @Cau = CONCAT(N'EXEC dbo.usp_GiaBan_CapNhat N''SP006'', ', CAST(@GiaCu + 100000 AS NVARCHAR(30)), N';');
EXEC #KyVongOK N'7-BanHang', N'Quản trị viên đổi giá SP006 khi hóa đơn còn nháp', N'admin', @Cau;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'7-BanHang', N'BR02: dòng hóa đơn giữ giá lúc thêm; TongTien = tổng dòng (BR05)',
       CASE WHEN CASE WHEN (SELECT DonGiaBan FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @HD AND MaSP = N'SP006') = @GiaCu
           AND (SELECT TongTien FROM dbo.HoaDon WHERE MaHoaDon = @HD) = (SELECT SUM(ThanhTien) FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @HD)
          THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'7-BanHang', N'Nhật ký đổi giá ghi admin, giá cũ và giá mới',
       CASE WHEN CASE WHEN EXISTS (SELECT 1 FROM dbo.NhatKyKiemToan WHERE TenBang = N'dbo.GiaBan' AND KhoaBanGhi = N'MaSP=SP006'
                       AND NguoiThucHien = N'admin' AND GiaTriCu = CONCAT(N'{"GiaBan":', @GiaCu, N'}') AND ThoiGian >= @t) THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @d1 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP006');
SET @Cau = CONCAT(N'EXEC dbo.usp_HoaDon_ThanhToan ', @HD, N', N''TIEN_MAT'';');
EXEC #KyVongLoi N'7-BanHang', N'Người khác không thanh toán hộ (50006)', N'bh02.nv', @Cau, 50006;
SET @Cau = CONCAT(N'EXEC dbo.usp_HoaDon_ThanhToan ', @HD, N', N''THE'';');
EXEC #KyVongOK N'7-BanHang', N'Người lập thanh toán', N'bh01.nv', @Cau;
SET @d2 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP006');
SET @s = (SELECT SoHoaDon FROM dbo.HoaDon WHERE MaHoaDon = @HD);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'7-BanHang', N'Tồn SP006 giảm đúng 2; sổ BAN_HANG ghi bh01.nv; HOAN_TAT',
       CASE WHEN CASE WHEN @d1 - @d2 = 2 AND (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @HD) = N'HOAN_TAT'
           AND (SELECT COUNT(*) FROM dbo.GiaoDichTonKho WHERE MaChungTu = @s AND LoaiGiaoDich = N'BAN_HANG' AND NguoiThucHien = @BH1) = 2
          THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@d1, N' -> ', @d2) AS NVARCHAR(400));
SET @Cau = CONCAT(N'EXEC dbo.usp_HoaDon_ThemSanPham ', @HD, N', N''SP006'', 1;');
EXEC #KyVongLoi N'7-BanHang', N'Thêm sản phẩm sau khi thanh toán bị chặn (50003)', N'bh01.nv', @Cau, 50003;

-- ============================================================ 8. Hủy / đổi trả (QL chi nhánh duyệt)
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Tao ', @HD, N', N''DOI_TRA'', N''Lỗi'', N''[{"MaSP":"SP006","SoLuong":1}]'', @Ma OUTPUT;');
EXEC #KyVongLoi N'8-DoiTra', N'NV kho không tạo yêu cầu đổi trả (50009)', N'kho01.nv', @Cau, 50009;
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Tao ', @HD, N', N''DOI_TRA'', N'' '', N''[{"MaSP":"SP006","SoLuong":1}]'', @Ma OUTPUT;');
EXEC #KyVongLoi N'8-DoiTra', N'Thiếu lý do (50028)', N'bh01.nv', @Cau, 50028;
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Tao ', @HD, N', N''DOI_TRA'', N''Lỗi'', N''[{"MaSP":"SP008","SoLuong":1}]'', @Ma OUTPUT;');
EXEC #KyVongLoi N'8-DoiTra', N'Sản phẩm không thuộc hóa đơn gốc (50019)', N'bh01.nv', @Cau, 50019;
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Tao ', @HD, N', N''DOI_TRA'', N''Lỗi'', N''[{"MaSP":"SP006","SoLuong":3}]'', @Ma OUTPUT;');
EXEC #KyVongLoi N'8-DoiTra', N'Trả nhiều hơn số đã mua (3 > 2) (50018)', N'bh01.nv', @Cau, 50018;
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Tao ', @HD, N', N''DOI_TRA'', N''Màn hình lỗi'', N''[{"MaSP":"SP006","SoLuong":1}]'', @Ma OUTPUT;');
EXEC #KyVongOK N'8-DoiTra', N'Yêu cầu đổi trả SP006 x1', N'bh01.nv', @Cau, @YC OUTPUT;
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Tao ', @HD, N', N''HUY'', N''Khách đổi ý'', NULL, @Ma OUTPUT;');
EXEC #KyVongLoi N'8-DoiTra', N'Không tạo yêu cầu thứ hai khi đang chờ duyệt (50003)', N'bh01.nv', @Cau, 50003;
SET @Sql = CONCAT(N'SELECT @Ma = COUNT(*) FROM dbo.vw_PhieuChoDuyet WHERE LoaiPhieu = N''YC_DOI_TRA'' AND MaPhieu = ', @YC, N';');
EXEC #Chay N'cn01.ql', @Sql, @n OUTPUT;
EXEC #Chay N'kho01.ql', @Sql, @n2 OUTPUT;
EXEC #Chay N'cn02.ql', @Sql, @Ma OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'8-DoiTra', N'Chờ duyệt: chỉ QL chi nhánh CN01 thấy (QL kho, QL CN02 không thấy)',
       CASE WHEN CASE WHEN @n = 1 AND @n2 = 0 AND @Ma = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N'/', @n2, N'/', @Ma) AS NVARCHAR(400));
SET @Sql = CONCAT(N'EXEC dbo.usp_YeuCau_Duyet ', @YC, N', 1;');
EXEC #KyVongLoi N'8-DoiTra', N'QL kho không duyệt đổi trả (50005)', N'kho01.ql', @Sql, 50005;
EXEC #KyVongLoi N'8-DoiTra', N'QL chi nhánh khác không duyệt (50005)', N'cn02.ql', @Sql, 50005;
SET @d1 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP006');
EXEC #KyVongOK  N'8-DoiTra', N'QL chi nhánh CN01 duyệt', N'cn01.ql', @Sql;
SET @d2 = (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP006');
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'8-DoiTra', N'Hàng trả về đúng KHO01 (+1); hóa đơn DA_DOI_TRA; NguoiDuyet = cn01.ql',
       CASE WHEN CASE WHEN @d2 - @d1 = 1 AND (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @HD) = N'DA_DOI_TRA'
           AND (SELECT NguoiDuyet FROM dbo.YeuCauHuyDoiTra WHERE MaYeuCau = @YC) = @QLCN1 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@d1, N' -> ', @d2) AS NVARCHAR(400));
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'8-DoiTra', N'Nhật ký DUYET yêu cầu ghi cn01.ql',
       CASE WHEN CASE WHEN EXISTS (SELECT 1 FROM dbo.NhatKyKiemToan WHERE TenBang = N'dbo.YeuCauHuyDoiTra' AND HanhDong = N'DUYET'
                       AND KhoaBanGhi LIKE CONCAT(N'MaYeuCau=', @YC, N';%') AND NguoiThucHien = N'cn01.ql') THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
EXEC #KyVongLoi N'8-DoiTra', N'Không duyệt lại yêu cầu đã duyệt (50003)', N'cn01.ql', @Sql, 50003;
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Tao ', @HD, N', N''DOI_TRA'', N''Lỗi'', N''[{"MaSP":"SP006","SoLuong":2}]'', @Ma OUTPUT;');
EXEC #KyVongLoi N'8-DoiTra', N'Tính cả lượng đã trả: trả thêm 2 (đã trả 1, mua 2) bị chặn (50018)', N'bh01.nv', @Cau, 50018;
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Tao ', @HD, N', N''DOI_TRA'', N''Lỗi'', N''[{"MaSP":"SP006","SoLuong":1}]'', @Ma OUTPUT;');
EXEC #KyVongOK N'8-DoiTra', N'Yêu cầu trả thêm 1 cái SP006', N'bh01.nv', @Cau, @YC2 OUTPUT;
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Duyet ', @YC2, N', 0;');
EXEC #KyVongOK N'8-DoiTra', N'QL chi nhánh từ chối', N'cn01.ql', @Cau;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'8-DoiTra', N'Từ chối: hóa đơn quay về DA_DOI_TRA (đã có lần trả được duyệt), tồn không đổi',
       CASE WHEN CASE WHEN (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @HD) = N'DA_DOI_TRA'
           AND (SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP006') = @d2 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Tao ', @HD, N', N''HUY'', N''Khách trả lại toàn bộ'', NULL, @Ma OUTPUT;');
EXEC #KyVongOK N'8-DoiTra', N'Yêu cầu HỦY: hệ thống tự lấy phần còn lại', N'bh01.nv', @Cau, @YC2 OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'8-DoiTra', N'Chi tiết yêu cầu hủy = phần chưa trả (SP006 x1, SP007 x1)',
       CASE WHEN CASE WHEN (SELECT SoLuongTra FROM dbo.ChiTietDoiTra WHERE MaYeuCau = @YC2 AND MaSP = N'SP006') = 1
           AND (SELECT SoLuongTra FROM dbo.ChiTietDoiTra WHERE MaYeuCau = @YC2 AND MaSP = N'SP007') = 1 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Duyet ', @YC2, N', 1;');
EXEC #KyVongOK N'8-DoiTra', N'QL chi nhánh duyệt hủy', N'cn01.ql', @Cau;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'8-DoiTra', N'Hóa đơn DA_HUY; tổng đã trả = số đã mua; nhật ký HUY ghi cn01.ql',
       CASE WHEN CASE WHEN (SELECT TrangThai FROM dbo.HoaDon WHERE MaHoaDon = @HD) = N'DA_HUY'
           AND NOT EXISTS (SELECT 1 FROM dbo.ChiTietHoaDon ct
                           WHERE ct.MaHoaDon = @HD AND ct.SoLuong <> (SELECT SUM(dt.SoLuongTra) FROM dbo.ChiTietDoiTra dt
                                 JOIN dbo.YeuCauHuyDoiTra y ON y.MaYeuCau = dt.MaYeuCau
                                 WHERE dt.MaHoaDon = ct.MaHoaDon AND dt.MaSP = ct.MaSP AND y.TrangThai = N'DA_DUYET'))
           AND EXISTS (SELECT 1 FROM dbo.NhatKyKiemToan WHERE KhoaBanGhi = N'SoHoaDon=' + @s AND HanhDong = N'HUY' AND NguoiThucHien = N'cn01.ql')
          THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Tao ', @HD, N', N''HUY'', N''Thử lại'', NULL, @Ma OUTPUT;');
EXEC #KyVongLoi N'8-DoiTra', N'Hóa đơn đã hủy không tạo yêu cầu mới (50003)', N'bh01.nv', @Cau, 50003;
-- Hóa đơn seed HD030001 (KHO01, bán khoảng 37 ngày trước) đã quá hạn SO_NGAY_DOI_TRA = 7
SET @n = (SELECT MaHoaDon FROM dbo.HoaDon WHERE SoHoaDon = N'HD030001' AND TrangThai = N'HOAN_TAT');
SET @n = ISNULL(@n, -1);   -- không có thì thủ tục báo 50002, kiểm tra sẽ SAI để nhóm biết seed đã đổi
SET @Cau = CONCAT(N'EXEC dbo.usp_YeuCau_Tao ', @n, N', N''HUY'', N''Quá hạn'', NULL, @Ma OUTPUT;');
EXEC #KyVongLoi N'8-DoiTra', N'Hóa đơn seed HD030001 quá 7 ngày bị chặn (50016)', N'bh01.nv', @Cau, 50016;

-- ============================================================ 9. Báo cáo tồn kho (chỉ số lượng) và tính nhất quán
EXEC #Chay N'kho01.ql', N'SELECT TOP (1) @Ma = CAST(TonCuoiKy AS INT) FROM dbo.vw_NhapXuatTon_Thang
                          WHERE MaKho = N''KHO01'' AND MaSP = N''SP001'' ORDER BY Thang DESC;', @n OUTPUT;
SET @n2 = (SELECT CAST(SoLuongTon AS INT) FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = N'SP001');
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'9-BaoCao', N'Nhập-xuất-tồn tháng: tồn cuối kỳ tháng mới nhất = TonKho (KHO01, SP001)',
       CASE WHEN CASE WHEN @n = @n2 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N' / ', @n2) AS NVARCHAR(400));
EXEC #Chay N'kho01.ql', N'SELECT @Ma = COUNT(*) FROM dbo.vw_HangChamLuanChuyen WHERE MaKho = N''KHO01'' AND MaSP IN (N''SP019'', N''SP020'');', @n OUTPUT;
EXEC #Chay N'kho01.ql', N'SELECT @Ma = COUNT(*) FROM dbo.vw_HangChamLuanChuyen WHERE MaKho = N''KHO01'' AND MaSP = N''SP001'';', @n2 OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'9-BaoCao', N'Hàng chậm luân chuyển: có SP019, SP020 (seed), không có SP001 (bán đều)',
       CASE WHEN CASE WHEN @n = 2 AND @n2 = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N'/', @n2) AS NVARCHAR(400));
EXEC #Chay N'kho01.ql', N'SELECT @Ma = COUNT(*) FROM dbo.vw_CanhBaoSapHet WHERE MaKho = N''KHO01'' AND MaSP = N''SP_DEMO'';', @n OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'9-BaoCao', N'Cảnh báo sắp hết có SP_DEMO tại KHO01 (tồn <= 10)',
       CASE WHEN CASE WHEN @n = 1 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(@n AS NVARCHAR(400));
EXEC #Chay N'admin', N'SELECT @Ma = COUNT(*) FROM dbo.vw_TongHopChiNhanh;', @n OUTPUT;
EXEC #Chay N'cn01.ql', N'SELECT @Ma = COUNT(*) FROM dbo.vw_TongHopChiNhanh WHERE MaChiNhanh = N''CN01'' AND TongSoLuongTon > 0;', @n2 OUTPUT;
EXEC #Chay N'kho01.nv', N'SELECT @Ma = COUNT(*) FROM dbo.vw_TongHopChiNhanh;', @Ma OUTPUT;
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'9-BaoCao', N'Tổng hợp chi nhánh: admin 3 dòng, QL CN01 chỉ CN01, NV kho 0',
       CASE WHEN CASE WHEN @n = 3 AND @n2 = 1 AND @Ma = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N'/', @n2, N'/', @Ma) AS NVARCHAR(400));
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'9-BaoCao', N'Không còn view giá trị tồn bằng tiền (vw_GiaTriTon đã bỏ)',
       CASE WHEN CASE WHEN OBJECT_ID(N'dbo.vw_GiaTriTon') IS NULL THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(NULL AS NVARCHAR(400));
SET @n = (SELECT COUNT(*) FROM dbo.vw_KiemTraNhatQuanTon);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'9-NhatQuan', N'TonKho khớp sổ GiaoDichTonKho sau toàn bộ test',
       CASE WHEN CASE WHEN @n = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(CONCAT(@n, N' dòng lệch') AS NVARCHAR(400));
SET @n = (SELECT COUNT(*) FROM dbo.TonKho WHERE SoLuongTon < 0);
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'9-NhatQuan', N'Không có dòng tồn âm',
       CASE WHEN CASE WHEN @n = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(@n AS NVARCHAR(400));
SET @n = (SELECT COUNT(*) FROM dbo.NhatKyKiemToan WHERE ThoiGian >= @t AND (NguoiThucHien IS NULL
          OR NguoiThucHien NOT IN (SELECT TenDangNhap FROM dbo.TaiKhoan)));
INSERT INTO #KetQua (Luong, KiemTra, KetQua, ChiTiet)
SELECT N'9-NhatQuan', N'Mọi dòng nhật ký trong lúc test đều ghi một tên đăng nhập có thật',
       CASE WHEN CASE WHEN @n = 0 THEN 1 ELSE 0 END = 1 THEN N'DAT' ELSE N'SAI' END,
       CAST(@n AS NVARCHAR(400));

-- ---------------------------------------------------------------- Trả lại dữ liệu đã thay đổi tạm
EXEC #Chay N'admin', N'DECLARE @g DECIMAL(18,2) = (SELECT GiaBan FROM dbo.GiaBan WHERE MaSP = N''SP006'') - 100000;
                       EXEC dbo.usp_GiaBan_CapNhat N''SP006'', @g;', NULL, @Loi OUTPUT;
EXEC sys.sp_set_session_context @key = N'MaNV', @value = NULL;   -- trả mật khẩu cũ bằng quyền DBA, nhật ký ghi login DBA
UPDATE dbo.TaiKhoan SET MatKhauBam = @HashCu WHERE TenDangNhap = N'kho01.nv';
GO

-- ---------------------------------------------------------------- Tổng hợp
SELECT STT, Luong, KiemTra, KetQua, ChiTiet FROM #KetQua ORDER BY STT;
SELECT Luong, COUNT(*) AS SoKiemTra, SUM(CASE WHEN KetQua = N'DAT' THEN 1 ELSE 0 END) AS Dat,
       SUM(CASE WHEN KetQua = N'SAI' THEN 1 ELSE 0 END) AS Sai
FROM #KetQua GROUP BY Luong ORDER BY Luong;
DECLARE @Sai INT = (SELECT COUNT(*) FROM #KetQua WHERE KetQua = N'SAI'), @Tong INT = (SELECT COUNT(*) FROM #KetQua);
PRINT CONCAT(N'>>> Kết quả: ', @Tong - @Sai, N'/', @Tong, N' kiểm tra ĐẠT.');
IF @Sai > 0 THROW 59998, N'Có kiểm tra SAI, xem bảng kết quả.', 1;
GO
