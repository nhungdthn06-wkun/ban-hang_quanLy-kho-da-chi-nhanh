-- ============================================================================
-- database/queries.sql  |  DT02 - Truy vấn mẫu cho ứng dụng và báo cáo  |  Lê Trung Phúc
--
-- Mỗi khối ứng với một màn hình. Ứng dụng Spring Boot (tài khoản dt02_app) dùng đúng các câu này
-- với tham số (?) thay cho biến DECLARE bên dưới.
--
-- QUY ƯỚC BẮT BUỘC (khớp roles_permissions.sql):
--   1. Danh tính KHÔNG do giao diện gửi lên. Backend xác thực (BCrypt) rồi, ở ĐẦU MỖI REQUEST, gọi
--      EXEC dbo.usp_PhienLamViec_Dat @TenDangNhap = <tên đăng nhập lấy từ Spring Security>;
--      và gọi lại với NULL trước khi trả kết nối về pool. Các thủ tục tự lấy người thực hiện từ phiên.
--   2. Thay đổi dữ liệu nghiệp vụ chỉ qua THỦ TỤC usp_*; dt02_app bị DENY ghi thẳng bảng chứng từ / tồn kho.
--   3. Đọc dữ liệu nghiệp vụ qua VIEW vw_*; view tự lọc theo phạm vi kho / chi nhánh của người đang đăng nhập.
--   4. Báo cáo tồn kho chỉ theo SỐ LƯỢNG (không có giá vốn bình quân nên không tính giá trị tồn bằng tiền).
--
-- Chạy thử cả file bằng tài khoản quản trị CSDL: file tự EXECUTE AS USER = 'dt02_app' để chạy với đúng
-- quyền của ứng dụng (dòng dưới), cuối file REVERT. Tên đăng nhập, mã kho, mã sản phẩm lấy theo seed của nhóm.
-- ============================================================================
SET NOCOUNT ON;
GO
EXECUTE AS USER = N'dt02_app';
GO

-- ============================================================================ 0. Đăng nhập (UC01)
-- B1. Lấy thông tin tài khoản; backend so mật khẩu bằng BCrypt với cột MatKhauBam (dt02_app không SELECT được cột này,
--     chỉ thủ tục này trả về).
DECLARE @TenDangNhap NVARCHAR(50) = N'bh01.nv';
EXEC dbo.usp_DangNhap_LayThongTin @TenDangNhap = @TenDangNhap;
-- B2. Đúng mật khẩu: gắn người dùng vào phiên làm việc (làm lại ở đầu MỖI request).
DECLARE @MaNV INT, @MaVaiTro NVARCHAR(30);
EXEC dbo.usp_PhienLamViec_Dat @TenDangNhap = @TenDangNhap, @MaNV = @MaNV OUTPUT, @MaVaiTro = @MaVaiTro OUTPUT;
SELECT @MaNV AS MaNV, @MaVaiTro AS MaVaiTro;
-- Người đang đăng nhập (dùng cho thanh tiêu đề)
SELECT nd.MaNV, nv.HoTen, nd.MaVaiTro, nd.MaChiNhanh, nd.TenDangNhap
FROM dbo.fn_NguoiDungHienTai() nd JOIN dbo.NhanVien nv ON nv.MaNV = nd.MaNV;
GO

-- ============================================================================ 1. Nhân viên bán hàng - Lập hóa đơn (UC14, UC15, UC16)
EXEC dbo.usp_PhienLamViec_Dat N'bh01.nv';
DECLARE @MaKho NVARCHAR(10) = N'KHO01', @TuKhoa NVARCHAR(100) = N'SP00';

-- 1.1 Kho được phân công (ô chọn kho)
SELECT k.MaKho, k.TenKho FROM dbo.fn_KhoPhamViHienTai() p JOIN dbo.Kho k ON k.MaKho = p.MaKho ORDER BY k.MaKho;

-- 1.2 Tra cứu giá và tồn tại kho đang bán (view tự giới hạn trong kho được phân công - BR09)
SELECT TOP (50) t.MaSP, t.TenSP, t.TenDanhMuc, t.TenDVT, g.GiaBan, t.SoLuongTon
FROM dbo.vw_TonKhoChiTiet t
LEFT JOIN dbo.GiaBan g ON g.MaSP = t.MaSP
WHERE t.MaKho = @MaKho AND (t.TenSP LIKE N'%' + @TuKhoa + N'%' OR t.MaSP LIKE @TuKhoa + N'%')
ORDER BY t.MaSP;

-- 1.3 Lập hóa đơn: tạo nháp, thêm từng dòng, thanh toán (người lập lấy từ phiên)
--   EXEC dbo.usp_HoaDon_Tao @MaKho, @MaKH, @MaHoaDon OUTPUT;
--   EXEC dbo.usp_HoaDon_ThemSanPham @MaHoaDon, N'SP012', 1;
--   EXEC dbo.usp_HoaDon_XoaSanPham  @MaHoaDon, N'SP012';
--   EXEC dbo.usp_HoaDon_ThanhToan   @MaHoaDon, N'TIEN_MAT';     -- TIEN_MAT | CHUYEN_KHOAN | THE
--   EXEC dbo.usp_HoaDon_XoaNhap     @MaHoaDon;                  -- bỏ hóa đơn chưa thanh toán

-- 1.4 Doanh thu của tôi hôm nay
SELECT ISNULL(SUM(d.DoanhThuThuan), 0) AS DoanhThuHomNay, ISNULL(SUM(d.SoHoaDon), 0) AS SoHoaDon
FROM dbo.vw_DoanhThuNgay d
WHERE d.MaNVBan = dbo.fn_MaNVHienTai() AND d.Ngay = CAST(SYSDATETIME() AS DATE);

-- 1.5 Hóa đơn đã lập (30 gần nhất)
SELECT TOP (30) MaHoaDon, SoHoaDon, NgayLap, NgayThanhToan, TenKhachHang, TongTien, TrangThai, HinhThucThanhToan
FROM dbo.vw_HoaDon WHERE NguoiLap = dbo.fn_MaNVHienTai() ORDER BY MaHoaDon DESC;

-- 1.6 Chi tiết một hóa đơn, kèm số lượng đã trả và còn được trả
DECLARE @MaHoaDon INT = (SELECT MAX(MaHoaDon) FROM dbo.vw_HoaDon WHERE NguoiLap = dbo.fn_MaNVHienTai());
SELECT MaSP, TenSP, SoLuong, DonGiaBan, ThanhTien, SoLuongDaTra, SoLuongConDuocTra
FROM dbo.vw_HoaDon_ChiTiet WHERE MaHoaDon = @MaHoaDon;

-- 1.7 Đổi trả, hủy đơn (UC16): hóa đơn còn trong hạn
SELECT h.MaHoaDon, h.SoHoaDon, h.NgayThanhToan, h.TongTien, h.TrangThai
FROM dbo.vw_HoaDon h
WHERE h.NguoiLap = dbo.fn_MaNVHienTai() AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
  AND DATEDIFF(DAY, h.NgayThanhToan, SYSDATETIME())
      <= ISNULL((SELECT TRY_CAST(GiaTri AS INT) FROM dbo.ThamSoHeThong WHERE TenThamSo = N'SO_NGAY_DOI_TRA'), 7);
--   Chỉ trả sản phẩm của chính hóa đơn đó, không vượt SoLuongConDuocTra (đã tính các lần trả đã duyệt):
--   EXEC dbo.usp_YeuCau_Tao @MaHoaDon, N'DOI_TRA', N'Hàng lỗi', N'[{"MaSP":"SP001","SoLuong":1}]', @MaYeuCau OUTPUT;
--   EXEC dbo.usp_YeuCau_Tao @MaHoaDon, N'HUY', N'Khách hủy', NULL, @MaYeuCau OUTPUT;   -- tự lấy phần còn lại
-- Yêu cầu của tôi
SELECT DISTINCT MaYeuCau, SoHoaDon, LoaiYeuCau, TrangThai, NgayYeuCau, NgayDuyet
FROM dbo.vw_YeuCauDoiTra WHERE NguoiYeuCau = dbo.fn_MaNVHienTai() ORDER BY MaYeuCau DESC;

-- 1.8 Khách hàng: tìm theo số điện thoại
SELECT MaKH, HoTen, SoDienThoai, Email FROM dbo.KhachHang WHERE SoDienThoai = N'0900000001' AND TrangThai = 1;
GO

-- ============================================================================ 2. Nhân viên kho - Phiếu nhập, xuất, điều chuyển, kiểm kê (UC11, UC12)
EXEC dbo.usp_PhienLamViec_Dat N'kho01.nv';
-- 2.1 Phiếu nhập: tạo -> ghi chi tiết (JSON) -> gửi duyệt
--   EXEC dbo.usp_PhieuNhap_Tao N'KHO01', N'NCC01', @MaPhieuNhap OUTPUT;
--   EXEC dbo.usp_ChungTu_LuuChiTiet N'PN', @MaPhieuNhap, N'[{"MaSP":"SP001","SoLuong":10,"DonGiaNhap":50000}]';
--   EXEC dbo.usp_PhieuNhap_GuiDuyet @MaPhieuNhap;
-- 2.2 Phiếu xuất khác: HUY_HONG | HAO_HUT | TRA_NCC (TRA_NCC bắt buộc MaNCC)
--   EXEC dbo.usp_PhieuXuat_Tao N'KHO01', N'HAO_HUT', NULL, @MaPhieuXuat OUTPUT;
--   EXEC dbo.usp_ChungTu_LuuChiTiet N'PX', @MaPhieuXuat, N'[{"MaSP":"SP004","SoLuong":1}]';
--   EXEC dbo.usp_PhieuXuat_GuiDuyet @MaPhieuXuat;
-- 2.3 Điều chuyển (lập tại kho XUẤT): tạo -> chi tiết -> gửi -> (QL kho xuất duyệt) -> NV kho xuất xuất hàng
--   EXEC dbo.usp_DieuChuyen_Tao N'KHO01', N'KHO03', @MaPhieuDC OUTPUT;
--   EXEC dbo.usp_ChungTu_LuuChiTiet N'DC', @MaPhieuDC, N'[{"MaSP":"SP005","SoLuong":4}]';
--   EXEC dbo.usp_DieuChuyen_GuiDuyet @MaPhieuDC;
--   EXEC dbo.usp_DieuChuyen_XuatHang @MaPhieuDC;          -- sau khi QL kho xuất duyệt
-- 2.4 Kiểm kê: tạo (chụp tồn sổ) -> ghi số thực tế -> gửi duyệt
--   EXEC dbo.usp_KiemKe_Tao N'KHO01', @MaPhieuKK OUTPUT;
--   EXEC dbo.usp_ChungTu_LuuChiTiet N'KK', @MaPhieuKK, N'[{"MaSP":"SP001","SoLuongThucTe":48}]';
--   EXEC dbo.usp_KiemKe_GuiDuyet @MaPhieuKK;
-- 2.5 Hủy chứng từ chưa xong (người lập, hoặc QL kho): EXEC dbo.usp_ChungTu_Huy N'PN', @MaPhieuNhap;
-- 2.6 Chứng từ của tôi
SELECT TOP (30) LoaiPhieu, MaPhieu, SoChungTu, MaKho, MaKhoNhan, TrangThai, NgayLap
FROM dbo.vw_ChungTu WHERE NguoiLap = dbo.fn_MaNVHienTai() ORDER BY NgayLap DESC;
-- 2.7 Chi tiết một chứng từ
SELECT TOP (20) c.MaSP, c.TenSP, c.SoLuong, c.DonGiaNhap, c.SoLuongNhan, c.ChenhLech, c.LyDo
FROM dbo.vw_ChungTu_ChiTiet c
WHERE c.LoaiPhieu = N'PN' AND c.MaPhieu = (SELECT MAX(MaPhieu) FROM dbo.vw_ChungTu WHERE LoaiPhieu = N'PN');
GO

-- ============================================================================ 3. Quản lý kho - Duyệt, xác nhận nhận, tồn kho (UC10, UC13, UC17)
EXEC dbo.usp_PhienLamViec_Dat N'kho01.ql';
DECLARE @MaKho NVARCHAR(10) = N'KHO01';

-- 3.1 Thẻ tổng quan (chỉ số lượng)
SELECT (SELECT COUNT(*) FROM dbo.vw_PhieuChoDuyet WHERE ViecCanLam = N'DUYET')         AS PhieuChoToiDuyet,
       (SELECT COUNT(*) FROM dbo.vw_PhieuChoDuyet WHERE ViecCanLam = N'XAC_NHAN_NHAN') AS PhieuChoToiNhan,
       (SELECT COUNT(*) FROM dbo.vw_TonKhoChiTiet WHERE MaKho = @MaKho AND SoLuongTon > 0) AS SoSKUConHang,
       (SELECT SUM(SoLuongTon) FROM dbo.vw_TonKhoChiTiet WHERE MaKho = @MaKho)         AS TongSoLuongTon,
       (SELECT COUNT(*) FROM dbo.vw_CanhBaoSapHet WHERE MaKho = @MaKho)                AS SKUDuoiNguong;

-- 3.2 Việc chờ tôi: view chỉ trả phiếu mà CHÍNH người đăng nhập được duyệt / được xác nhận nhận
--     (PN/PX/KK của kho tôi quản lý; DC chờ duyệt nếu tôi là QL kho XUẤT; DC chờ nhận nếu tôi là QL kho NHẬN)
SELECT LoaiPhieu, ViecCanLam, MaPhieu, SoChungTu, MaKho, MaKhoNhan, TenNguoiLap, NgayLap, SoDong, TongSoLuong
FROM dbo.vw_PhieuChoDuyet ORDER BY NgayLap;
--   EXEC dbo.usp_PhieuNhap_Duyet     @MaPhieu, @DongY = 1;   -- 0 = từ chối; người lập không tự duyệt (BR13)
--   EXEC dbo.usp_PhieuXuat_Duyet     @MaPhieu, 1;
--   EXEC dbo.usp_KiemKe_Duyet        @MaPhieu, 1;
--   EXEC dbo.usp_DieuChuyen_Duyet    @MaPhieu, 1;            -- chỉ QL kho XUẤT
--   EXEC dbo.usp_DieuChuyen_NhanHang @MaPhieu, NULL;         -- chỉ QL kho NHẬN; NULL = nhận đủ
--   EXEC dbo.usp_DieuChuyen_NhanHang @MaPhieu, N'[{"MaSP":"SP005","SoLuongNhan":3,"LyDoChenhLech":"Vỡ 1 cái"}]';

-- 3.3 Tồn kho theo số lượng
SELECT MaSP, TenSP, TenDanhMuc, TenDVT, SoLuongTon, NgayCapNhat
FROM dbo.vw_TonKhoChiTiet WHERE MaKho = @MaKho ORDER BY SoLuongTon DESC;

-- 3.4 Lịch sử nhập - xuất của một sản phẩm
SELECT TOP (50) NgayGiaoDich, LoaiGiaoDich, SoLuongThayDoi, SoDuSau, MaChungTu, NguoiThucHien
FROM dbo.vw_LichSuNhapXuat WHERE MaKho = @MaKho AND MaSP = N'SP002' ORDER BY MaGiaoDich DESC;

-- 3.5 Nhập - xuất - tồn tháng này (theo số lượng)
SELECT MaSP, TonDauKy, NhapMua, NhanDieuChuyen, HangTraLai, BanHang, XuatKhac, XuatDieuChuyen, DieuChinhKiemKe, TonCuoiKy
FROM dbo.vw_NhapXuatTon_Thang
WHERE MaKho = @MaKho AND Thang = DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1)
ORDER BY MaSP;

-- 3.6 Hàng sắp hết và hàng chậm luân chuyển
SELECT MaSP, TenSP, SoLuongTon, Nguong FROM dbo.vw_CanhBaoSapHet WHERE MaKho = @MaKho ORDER BY SoLuongTon;
SELECT TOP (20) MaSP, TenSP, SoLuongTon, LanBanCuoi, SoNgayKhongBan
FROM dbo.vw_HangChamLuanChuyen WHERE MaKho = @MaKho ORDER BY SoNgayKhongBan DESC;
GO

-- ============================================================================ 4. Quản lý chi nhánh - Tổng quan, duyệt hủy/đổi trả (UC08, UC09, UC16, UC17)
EXEC dbo.usp_PhienLamViec_Dat N'cn01.ql';

-- 4.1 Doanh thu hôm nay, hôm qua, tháng này (view tự giới hạn trong chi nhánh của tôi)
SELECT SUM(CASE WHEN Ngay = CAST(SYSDATETIME() AS DATE) THEN DoanhThuThuan END) AS HomNay,
       SUM(CASE WHEN Ngay = DATEADD(DAY, -1, CAST(SYSDATETIME() AS DATE)) THEN DoanhThuThuan END) AS HomQua,
       SUM(CASE WHEN Ngay >= DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1) THEN DoanhThuThuan END) AS ThangNay,
       SUM(CASE WHEN Ngay >= DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1) THEN SoHoaDon END) AS SoHoaDonThang
FROM dbo.vw_DoanhThuNgay;

-- 4.2 Doanh thu theo kho trong 30 ngày (biểu đồ)
SELECT Ngay, MaKho, SUM(DoanhThuThuan) AS DoanhThu
FROM dbo.vw_DoanhThuNgay
WHERE Ngay >= DATEADD(DAY, -30, CAST(SYSDATETIME() AS DATE))
GROUP BY Ngay, MaKho ORDER BY Ngay, MaKho;

-- 4.3 Yêu cầu hủy / đổi trả chờ tôi duyệt (QL chi nhánh không duyệt phiếu kho thay QL kho)
SELECT LoaiPhieu, MaPhieu, SoChungTu, MaKho, TenNguoiLap, NgayLap, SoDong, TongSoLuong
FROM dbo.vw_PhieuChoDuyet ORDER BY NgayLap;
--   EXEC dbo.usp_YeuCau_Duyet @MaYeuCau, 1;    -- 0 = từ chối; một yêu cầu chỉ duyệt được một lần
SELECT MaYeuCau, SoHoaDon, LoaiYeuCau, MaSP, SoLuongTra, TienHoan, LyDo
FROM dbo.vw_YeuCauDoiTra WHERE TrangThai = N'CHO_DUYET' ORDER BY MaYeuCau;

-- 4.4 Top 10 sản phẩm bán chạy của chi nhánh trong tháng
SELECT TOP (10) ct.MaSP, ct.TenSP, SUM(ct.SoLuong) AS SoLuongBan, SUM(ct.ThanhTien) AS DoanhThu
FROM dbo.vw_HoaDon_ChiTiet ct
JOIN dbo.vw_HoaDon h ON h.MaHoaDon = ct.MaHoaDon
WHERE h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
  AND h.NgayThanhToan >= DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1)
GROUP BY ct.MaSP, ct.TenSP ORDER BY SoLuongBan DESC;

-- 4.5 Tổng hợp chi nhánh (số lượng tồn, số dòng sắp hết, doanh thu)
SELECT * FROM dbo.vw_TongHopChiNhanh;
GO

-- ============================================================================ 5. Quản trị viên (UC02 - UC07, UC17)
EXEC dbo.usp_PhienLamViec_Dat N'admin';
-- 5.1 Thẻ tổng quan
SELECT (SELECT COUNT(*) FROM dbo.NhanVien) AS TongNhanVien,
       (SELECT COUNT(*) FROM dbo.TaiKhoan WHERE TrangThai = 0) AS TaiKhoanDaKhoa,
       (SELECT COUNT(*) FROM dbo.ChiNhanh WHERE TrangThai = 1) AS ChiNhanhHoatDong,
       (SELECT SUM(DoanhThuThuan) FROM dbo.vw_DoanhThuNgay
        WHERE Ngay >= DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1)) AS DoanhThuThangToanHeThong;
-- 5.2 Tổng hợp theo chi nhánh
SELECT * FROM dbo.vw_TongHopChiNhanh ORDER BY DoanhThuThuan DESC;
-- 5.3 Người dùng và tài khoản (không có mật khẩu băm; chỉ quản trị viên thấy)
SELECT MaNV, HoTen, TenVaiTro, TenChiNhanh, TenDangNhap, TaiKhoanHoatDong, KhoPhanCong
FROM dbo.vw_NguoiDungTaiKhoan ORDER BY MaNV;
-- 5.4 Quản lý danh mục, nhân viên, tài khoản, phân công kho: UPDATE/INSERT thẳng bảng danh mục được,
--     trigger chỉ cho QUAN_TRI và ghi nhật ký. Ví dụ khóa tài khoản:
--   UPDATE dbo.TaiKhoan SET TrangThai = 0 WHERE TenDangNhap = N'bh03.nv';
-- 5.5 Đổi giá bán (BR02; chỉ QUAN_TRI)
--   EXEC dbo.usp_GiaBan_CapNhat N'SP001', 1290000;
-- 5.6 Giá bán tại một thời điểm (bảng Temporal GiaBan)
SELECT MaSP, GiaBan, NguoiCapNhat, ApDungTuUTC, ApDungDenUTC
FROM dbo.fn_GiaTaiThoiDiem(N'SP001', DATEADD(DAY, -30, SYSUTCDATETIME()));
-- 5.7 Tham số hệ thống
SELECT TenThamSo, GiaTri, MoTa FROM dbo.ThamSoHeThong ORDER BY TenThamSo;
-- 5.8 Nhật ký hoạt động 7 ngày gần nhất (chỉ quản trị viên thấy)
SELECT TOP (100) ThoiGian, NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi
FROM dbo.vw_NhatKyKiemToan WHERE ThoiGian >= DATEADD(DAY, -7, SYSDATETIME()) ORDER BY MaNhatKy DESC;
GO

-- Trả kết nối về pool: xóa người dùng khỏi phiên
EXEC dbo.usp_PhienLamViec_Dat NULL;
GO
REVERT;
GO
