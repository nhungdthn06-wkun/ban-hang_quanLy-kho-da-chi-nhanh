-- ============================================================================
-- database/queries.sql  |  DT02 - Truy vấn mẫu cho ứng dụng và báo cáo  |  Lê Trung Phúc
--
-- Mỗi khối ứng với một màn hình trong bản mô phỏng giao diện. Ứng dụng Spring Boot (tài khoản dt02_app)
-- dùng các truy vấn này với tham số (?) thay cho các biến DECLARE bên dưới.
-- Quy ước: mọi thay đổi dữ liệu nghiệp vụ gọi THỦ TỤC (usp_*), không UPDATE thẳng bảng chứng từ / tồn kho.
-- ============================================================================
SET NOCOUNT ON;
GO

-- ============================================================================ 0. Đăng nhập (UC01)
-- B1. Lấy thông tin tài khoản; ứng dụng so mật khẩu bằng BCrypt với cột MatKhauBam.
DECLARE @TenDangNhap NVARCHAR(50) = N'bh01.nv';
EXEC dbo.usp_DangNhap_LayThongTin @TenDangNhap = @TenDangNhap;
-- B2. Đúng mật khẩu: đặt người dùng cho phiên làm việc (làm lại mỗi khi mượn kết nối từ pool).
EXEC dbo.usp_PhienLamViec_Dat @MaNV = 5;
GO

-- ============================================================================ 1. Nhân viên bán hàng - Lập hóa đơn (UC14, UC15)
DECLARE @MaNV INT = 5, @MaKho NVARCHAR(10) = N'KHO01', @TuKhoa NVARCHAR(100) = N'Điện thoại';

-- 1.1 Kho được phân công của nhân viên (ô "Kho: Hà Nội 1")
SELECT k.MaKho, k.TenKho FROM dbo.PhanCongKho pc JOIN dbo.Kho k ON k.MaKho = pc.MaKho WHERE pc.MaNV = @MaNV;

-- 1.2 Tra cứu giá và tồn tại kho đang bán (chỉ kho trong phạm vi - BR09)
SELECT TOP (50) MaSP, TenSP, TenDanhMuc, TenDVT, GiaBanHienHanh, SoLuongTon
FROM dbo.vw_TonKho_PhamVi
WHERE MaKho = @MaKho AND (TenSP LIKE N'%' + @TuKhoa + N'%' OR MaSP = @TuKhoa)
ORDER BY TenSP;

-- 1.3 Lập hóa đơn: tạo nháp, thêm từng dòng, thanh toán
--   EXEC dbo.usp_HoaDon_Tao @MaKho, @MaKH, @MaNV, @MaHoaDon OUTPUT;
--   EXEC dbo.usp_HoaDon_ThemSanPham @MaHoaDon, N'SP012', 1;
--   EXEC dbo.usp_HoaDon_XoaSanPham  @MaHoaDon, N'SP012';
--   EXEC dbo.usp_HoaDon_ThanhToan   @MaHoaDon, N'TIEN_MAT';     -- TIEN_MAT | CHUYEN_KHOAN | THE
--   EXEC dbo.usp_HoaDon_XoaNhap     @MaHoaDon, @MaNV;           -- bỏ hóa đơn chưa thanh toán

-- 1.4 Doanh thu của tôi hôm nay
SELECT ISNULL(SUM(DoanhThuThuan), 0) AS DoanhThuHomNay, ISNULL(SUM(SoHoaDon), 0) AS SoHoaDon
FROM dbo.vw_DoanhThuNgay WHERE MaNVBan = @MaNV AND Ngay = CAST(SYSDATETIME() AS DATE);

-- 1.5 Hóa đơn đã lập (30 gần nhất)
SELECT TOP (30) h.MaHoaDon, h.SoHoaDon, h.NgayLap, h.NgayThanhToan, kh.HoTen AS KhachHang,
       h.TongTien, h.TrangThai, h.HinhThucThanhToan
FROM dbo.HoaDon h JOIN dbo.KhachHang kh ON kh.MaKH = h.MaKH
WHERE h.NguoiLap = @MaNV
ORDER BY h.MaHoaDon DESC;

-- 1.6 Chi tiết một hóa đơn
DECLARE @MaHoaDon INT = (SELECT MAX(MaHoaDon) FROM dbo.HoaDon WHERE NguoiLap = @MaNV);
SELECT ct.MaSP, sp.TenSP, ct.SoLuong, ct.DonGiaBan, ct.ThanhTien
FROM dbo.ChiTietHoaDon ct JOIN dbo.SanPham sp ON sp.MaSP = ct.MaSP
WHERE ct.MaHoaDon = @MaHoaDon;

-- 1.7 Đổi trả, hủy đơn (UC16): hóa đơn còn trong hạn đổi trả
SELECT h.MaHoaDon, h.SoHoaDon, h.NgayThanhToan, h.TongTien, h.TrangThai
FROM dbo.HoaDon h
WHERE h.NguoiLap = @MaNV AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
  AND DATEDIFF(DAY, h.NgayThanhToan, SYSDATETIME())
      <= ISNULL((SELECT TRY_CAST(GiaTri AS INT) FROM dbo.ThamSoHeThong WHERE TenThamSo = N'SO_NGAY_DOI_TRA'), 7);
--   EXEC dbo.usp_YeuCau_Tao @MaHoaDon, N'DOI_TRA', @MaNV, N'Hàng lỗi', N'[{"MaSP":"SP001","SoLuong":1}]', @MaYeuCau OUTPUT;
--   EXEC dbo.usp_YeuCau_Tao @MaHoaDon, N'HUY',     @MaNV, N'Khách hủy', NULL, @MaYeuCau OUTPUT;

-- 1.8 Khách hàng: tìm theo số điện thoại
SELECT MaKH, HoTen, SoDienThoai, Email FROM dbo.KhachHang WHERE SoDienThoai = N'0900000001' AND TrangThai = 1;
GO

-- ============================================================================ 2. Nhân viên kho - Phiếu nhập, xuất, kiểm kê (UC11, UC12)
DECLARE @MaNV INT = 4, @MaKho NVARCHAR(10) = N'KHO01';
-- 2.1 Lập phiếu nhập
--   EXEC dbo.usp_PhieuNhap_Tao @MaKho, N'NCC01', @MaNV, @MaPhieuNhap OUTPUT;
--   INSERT INTO dbo.ChiTietPhieuNhap (MaPhieuNhap, MaSP, SoLuong, DonGiaNhap) VALUES (@MaPhieuNhap, N'SP001', 10, 50000);
--   EXEC dbo.usp_PhieuNhap_GuiDuyet @MaPhieuNhap;                 -- nút "Gửi duyệt"
-- 2.2 Phiếu xuất khác: HUY_HONG | HAO_HUT | TRA_NCC (TRA_NCC bắt buộc MaNCC)
--   EXEC dbo.usp_PhieuXuat_Tao @MaKho, N'HAO_HUT', NULL, @MaNV, @MaPhieuXuat OUTPUT;
-- 2.3 Kiểm kê
--   EXEC dbo.usp_KiemKe_Tao @MaKho, @MaNV, @MaPhieuKK OUTPUT;
--   UPDATE dbo.ChiTietKiemKe SET SoLuongThucTe = 48 WHERE MaPhieuKK = @MaPhieuKK AND MaSP = N'SP001';
--   EXEC dbo.usp_KiemKe_GuiDuyet @MaPhieuKK;
-- 2.4 Danh sách phiếu nhập của tôi
SELECT TOP (30) p.MaPhieuNhap, p.SoChungTu, p.MaNCC, ncc.TenNCC, p.TrangThai, p.NgayLap,
       (SELECT SUM(SoLuong * DonGiaNhap) FROM dbo.ChiTietPhieuNhap c WHERE c.MaPhieuNhap = p.MaPhieuNhap) AS GiaTri
FROM dbo.PhieuNhap p JOIN dbo.NhaCungCap ncc ON ncc.MaNCC = p.MaNCC
WHERE p.NguoiLap = @MaNV ORDER BY p.MaPhieuNhap DESC;
GO

-- ============================================================================ 3. Quản lý kho - Duyệt phiếu và tồn kho (UC10, UC13, UC17)
DECLARE @MaNV INT = 3, @MaKho NVARCHAR(10) = N'KHO01';
EXEC dbo.usp_PhienLamViec_Dat @MaNV;

-- 3.1 Thẻ tổng quan: phiếu chờ duyệt, giá trị tồn, số SKU, SKU dưới ngưỡng
SELECT (SELECT COUNT(*) FROM dbo.vw_PhieuChoDuyet WHERE MaKho = @MaKho AND LoaiPhieu IN (N'PN', N'PX', N'KK', N'DC')) AS PhieuChoDuyet,
       (SELECT SUM(GiaTriTon) FROM dbo.vw_GiaTriTon WHERE MaKho = @MaKho) AS GiaTriTonKho,
       (SELECT COUNT(*) FROM dbo.TonKho WHERE MaKho = @MaKho) AS TongSKU,
       (SELECT COUNT(*) FROM dbo.vw_CanhBaoSapHet WHERE MaKho = @MaKho) AS SKUDuoiNguong;

-- 3.2 Bảng phiếu chờ duyệt
SELECT LoaiPhieu, MaPhieu, SoChungTu, TenNguoiLap, NgayLap, GiaTri
FROM dbo.vw_PhieuChoDuyet
WHERE MaKho IN (SELECT MaKho FROM dbo.fn_KhoDuocXem(@MaNV)) AND LoaiPhieu IN (N'PN', N'PX', N'KK', N'DC')
ORDER BY NgayLap;
--   EXEC dbo.usp_PhieuNhap_Duyet @MaPhieu, @MaNV, @DongY = 1;   -- 0 = từ chối
--   EXEC dbo.usp_PhieuXuat_Duyet @MaPhieu, @MaNV, 1;
--   EXEC dbo.usp_KiemKe_Duyet    @MaPhieu, @MaNV, 1;

-- 3.3 Tồn kho và giá trị
SELECT v.MaSP, v.TenSP, v.SoLuongTon, g.DonGiaNhapGanNhat, g.GiaTriTon
FROM dbo.vw_TonKho_PhamVi v JOIN dbo.vw_GiaTriTon g ON g.MaKho = v.MaKho AND g.MaSP = v.MaSP
WHERE v.MaKho = @MaKho ORDER BY g.GiaTriTon DESC;

-- 3.4 Lịch sử giao dịch của một sản phẩm
SELECT TOP (50) NgayGiaoDich, LoaiGiaoDich, SoLuongThayDoi, SoDuSau, MaChungTu, NguoiThucHien
FROM dbo.vw_LichSuNhapXuat WHERE MaKho = @MaKho AND MaSP = N'SP002' ORDER BY MaGiaoDich DESC;

-- 3.5 Nhập - xuất - tồn tháng này
SELECT MaSP, TongTang, TongGiam, ThayDoiRong
FROM dbo.vw_NhapXuatTon_Thang
WHERE MaKho = @MaKho AND Thang = DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1);

-- 3.6 Hàng chậm luân chuyển
SELECT TOP (20) MaSP, SoLuongTon, LanBanCuoi FROM dbo.vw_HangChamLuanChuyen WHERE MaKho = @MaKho ORDER BY LanBanCuoi;
GO

-- ============================================================================ 4. Quản lý chi nhánh - Tổng quan (UC08, UC09, UC16, UC17)
DECLARE @MaNV INT = 2, @MaChiNhanh NVARCHAR(10) = N'CN01';
EXEC dbo.usp_PhienLamViec_Dat @MaNV;

-- 4.1 Doanh thu hôm nay, hôm qua, tháng này
SELECT SUM(CASE WHEN Ngay = CAST(SYSDATETIME() AS DATE) THEN DoanhThuThuan END) AS HomNay,
       SUM(CASE WHEN Ngay = DATEADD(DAY, -1, CAST(SYSDATETIME() AS DATE)) THEN DoanhThuThuan END) AS HomQua,
       SUM(CASE WHEN Ngay >= DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1) THEN DoanhThuThuan END) AS ThangNay,
       SUM(CASE WHEN Ngay >= DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1) THEN SoHoaDon END) AS SoHoaDonThang
FROM dbo.vw_DoanhThuNgay WHERE MaChiNhanh = @MaChiNhanh;

-- 4.2 Doanh thu theo kho trong 30 ngày (biểu đồ)
SELECT Ngay, MaKho, SUM(DoanhThuThuan) AS DoanhThu
FROM dbo.vw_DoanhThuNgay
WHERE MaChiNhanh = @MaChiNhanh AND Ngay >= DATEADD(DAY, -30, CAST(SYSDATETIME() AS DATE))
GROUP BY Ngay, MaKho ORDER BY Ngay, MaKho;

-- 4.3 Phiếu chuyển kho và yêu cầu đổi trả chờ chi nhánh duyệt
SELECT LoaiPhieu, MaPhieu, SoChungTu, MaKho, TenNguoiLap, NgayLap, GiaTri
FROM dbo.vw_PhieuChoDuyet
WHERE MaChiNhanh = @MaChiNhanh AND LoaiPhieu IN (N'DC', N'YC_HUY', N'YC_DOI_TRA')
ORDER BY NgayLap;
--   EXEC dbo.usp_DieuChuyen_Duyet @MaPhieuDC, @MaNV, 1;
--   EXEC dbo.usp_YeuCau_Duyet     @MaYeuCau,  @MaNV, 1;

-- 4.4 Top 10 sản phẩm bán chạy của chi nhánh trong tháng
SELECT TOP (10) ct.MaSP, sp.TenSP, SUM(ct.SoLuong) AS SoLuongBan, SUM(ct.ThanhTien) AS DoanhThu
FROM dbo.ChiTietHoaDon ct
JOIN dbo.HoaDon h  ON h.MaHoaDon = ct.MaHoaDon
JOIN dbo.Kho k     ON k.MaKho = h.MaKho
JOIN dbo.SanPham sp ON sp.MaSP = ct.MaSP
WHERE k.MaChiNhanh = @MaChiNhanh AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
  AND h.NgayThanhToan >= DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1)
GROUP BY ct.MaSP, sp.TenSP ORDER BY SoLuongBan DESC;

-- 4.5 Phân công nhân viên trong chi nhánh
SELECT MaNV, HoTen, TenVaiTro, TenDangNhap, KhoPhanCong, TaiKhoanHoatDong
FROM dbo.vw_NguoiDungTaiKhoan WHERE MaChiNhanh = @MaChiNhanh ORDER BY MaVaiTro, HoTen;
GO

-- ============================================================================ 5. Quản trị viên (UC02 - UC07, UC17)
EXEC dbo.usp_PhienLamViec_Dat 1;
-- 5.1 Thẻ tổng quan
SELECT (SELECT COUNT(*) FROM dbo.NhanVien) AS TongNhanVien,
       (SELECT COUNT(*) FROM dbo.TaiKhoan WHERE TrangThai = 0) AS TaiKhoanDaKhoa,
       (SELECT COUNT(*) FROM dbo.ChiNhanh WHERE TrangThai = 1) AS ChiNhanhHoatDong,
       (SELECT SUM(DoanhThuThuan) FROM dbo.vw_DoanhThuNgay
        WHERE Ngay >= DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1)) AS DoanhThuThangToanHeThong;
-- 5.2 Doanh thu, tồn theo chi nhánh
SELECT * FROM dbo.vw_TongHopChiNhanh ORDER BY DoanhThuThuan DESC;
-- 5.3 Người dùng và tài khoản (không có mật khẩu băm)
SELECT * FROM dbo.vw_NguoiDungTaiKhoan ORDER BY MaNV;
-- 5.4 Khóa / mở khóa tài khoản (trigger ghi nhật ký)
--   UPDATE dbo.TaiKhoan SET TrangThai = 0 WHERE MaTaiKhoan = @MaTaiKhoan;
-- 5.5 Đổi giá bán (BR02)
--   EXEC dbo.usp_GiaBan_CapNhat N'SP001', 1290000, 1;
-- 5.6 Lịch sử giá của một sản phẩm (Temporal Table)
SELECT MaSP, GiaBan, NguoiCapNhat, SysStartTime AS TuUTC, SysEndTime AS DenUTC
FROM dbo.GiaBan FOR SYSTEM_TIME ALL WHERE MaSP = N'SP001' ORDER BY SysStartTime;
-- 5.7 Tham số hệ thống
SELECT TenThamSo, GiaTri, MoTa FROM dbo.ThamSoHeThong ORDER BY TenThamSo;
-- 5.8 Nhật ký hoạt động 7 ngày gần nhất
SELECT TOP (100) ThoiGian, NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi
FROM dbo.NhatKyKiemToan WHERE ThoiGian >= DATEADD(DAY, -7, SYSDATETIME()) ORDER BY MaNhatKy DESC;
GO

EXEC dbo.usp_PhienLamViec_Dat NULL;
GO
