-- ============================================================================
-- database/queries.sql  |  DT02 - Truy vấn mẫu cho ứng dụng và báo cáo  |  Lê Trung Phúc
--
-- Mục 0-5: mỗi khối ứng với một màn hình. Mục 6 (cuối file): 20 truy vấn nghiệp vụ độc lập Q01-Q20.
-- Với mục 0-5, ứng dụng Spring Boot (tài khoản dt02_app) dùng đúng các câu này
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
-- quyền của ứng dụng (dòng dưới), hết mục 5 thì REVERT. Tên đăng nhập, mã kho, mã sản phẩm lấy theo seed của nhóm.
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

-- ============================================================================ 6. HAI MƯƠI TRUY VẤN NGHIỆP VỤ ĐỘC LẬP (Q01 - Q20)
-- Mỗi câu chạy độc lập (bôi đen từ dòng -- Qxx đến dấu ; rồi F5) và chỉ ĐỌC dữ liệu.
-- KHÁC các mục 0-5: phần này đọc thẳng bảng gốc nên chạy bằng tài khoản quản trị CSDL (sau REVERT ở trên);
-- dt02_app bị DENY các bảng giao dịch nên không chạy được, đúng với thiết kế phân quyền.
-- (Q01-Q20 ở đây không liên quan tới Q1-Q4 của bộ đo hiệu năng trong database/performance.)
--
-- Quy ước "hóa đơn bán hợp lệ": TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA'), giống bộ đo hiệu năng.
-- "Doanh số" trong phần này là doanh số GỘP theo hóa đơn, CHƯA trừ hàng trả; doanh thu thuần xem vw_DoanhThuNgay.
--
--   Kỹ thuật bắt buộc                         | Câu
--   ------------------------------------------+---------------------------
--   INNER JOIN nhiều bảng                     | Q01
--   OUTER JOIN (LEFT / FULL)                  | Q02, Q03, Q04, Q14, Q15
--   GROUP BY + HAVING                         | Q05, Q06, Q12
--   GROUP BY ROLLUP                           | Q07
--   Truy vấn con tương quan                   | Q08, Q09
--   NOT EXISTS                                | Q10, Q11
--   Phép chia quan hệ                         | Q11 (NOT EXISTS lồng nhau), Q12 (đếm)
--   CTE đệ quy                                | Q13, Q14 (trên DanhMucSanPham.MaDanhMucCha), Q15 (sinh lịch)
--   Window function                           | Q16, Q17, Q18, Q19
--   PIVOT                                     | Q20

-- Q01. 20 dòng bán hàng gần nhất: bán gì, ở kho / chi nhánh nào, cho ai, ai lập hóa đơn?
-- Kỹ thuật: INNER JOIN 7 bảng, TOP + ORDER BY
SELECT TOP (20) h.SoHoaDon, h.NgayLap, cn.TenChiNhanh, k.TenKho, kh.HoTen AS KhachHang, nv.HoTen AS NguoiLap,
       sp.TenSP, ct.SoLuong, ct.DonGiaBan, ct.ThanhTien
FROM dbo.HoaDon h
JOIN dbo.ChiTietHoaDon ct ON ct.MaHoaDon = h.MaHoaDon
JOIN dbo.SanPham sp       ON sp.MaSP = ct.MaSP
JOIN dbo.Kho k            ON k.MaKho = h.MaKho
JOIN dbo.ChiNhanh cn      ON cn.MaChiNhanh = k.MaChiNhanh
JOIN dbo.KhachHang kh     ON kh.MaKH = h.MaKH
JOIN dbo.NhanVien nv      ON nv.MaNV = h.NguoiLap
WHERE h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
ORDER BY h.NgayLap DESC, h.MaHoaDon DESC, ct.MaSP;
GO

-- Q02. Sản phẩm nào chưa từng xuất hiện trên hóa đơn nào?
-- Kỹ thuật: LEFT OUTER JOIN + IS NULL
SELECT sp.MaSP, sp.TenSP, dm.TenDanhMuc
FROM dbo.SanPham sp
JOIN dbo.DanhMucSanPham dm     ON dm.MaDanhMuc = sp.MaDanhMuc
LEFT JOIN dbo.ChiTietHoaDon ct ON ct.MaSP = sp.MaSP
WHERE ct.MaHoaDon IS NULL
ORDER BY sp.MaSP;
GO

-- Q03. Mỗi kho có bao nhiêu phiếu nhập và phiếu xuất khác đã hoàn tất (kho chưa có phiếu vẫn hiện, ghi 0)?
-- Kỹ thuật: LEFT OUTER JOIN với bảng dẫn xuất đã gom nhóm (tránh nhân đôi dòng khi nối hai bảng con)
SELECT k.MaKho, k.TenKho, ISNULL(pn.SoPhieu, 0) AS SoPhieuNhap, ISNULL(px.SoPhieu, 0) AS SoPhieuXuatKhac
FROM dbo.Kho k
LEFT JOIN (SELECT MaKho, COUNT(*) AS SoPhieu FROM dbo.PhieuNhap
           WHERE TrangThai = N'HOAN_TAT' GROUP BY MaKho) pn ON pn.MaKho = k.MaKho
LEFT JOIN (SELECT MaKho, COUNT(*) AS SoPhieu FROM dbo.PhieuXuat
           WHERE TrangThai = N'HOAN_TAT' GROUP BY MaKho) px ON px.MaKho = k.MaKho
ORDER BY k.MaKho;
GO

-- Q04. Đối chiếu số lượng điều chuyển ĐI và ĐẾN của từng kho, kể cả kho chỉ có một chiều.
-- Kỹ thuật: FULL OUTER JOIN + COALESCE
SELECT COALESCE(ra.MaKho, vao.MaKho) AS MaKho,
       ISNULL(ra.SoLuong, 0) AS SoLuongChuyenDi, ISNULL(vao.SoLuong, 0) AS SoLuongChuyenDen,
       ISNULL(vao.SoLuong, 0) - ISNULL(ra.SoLuong, 0) AS ChenhLechRong
FROM (SELECT MaKho, -SUM(SoLuongThayDoi) AS SoLuong FROM dbo.GiaoDichTonKho
      WHERE LoaiGiaoDich = N'DIEU_CHUYEN_RA' GROUP BY MaKho) ra
FULL OUTER JOIN
     (SELECT MaKho, SUM(SoLuongThayDoi) AS SoLuong FROM dbo.GiaoDichTonKho
      WHERE LoaiGiaoDich = N'DIEU_CHUYEN_VAO' GROUP BY MaKho) vao ON vao.MaKho = ra.MaKho
ORDER BY MaKho;
GO

-- Q05. Sản phẩm chủ lực: trong 90 ngày qua bán từ 3.000 đơn vị trở lên VÀ đạt doanh số trên 50 tỷ đồng.
-- Kỹ thuật: GROUP BY + HAVING nhiều điều kiện
SELECT sp.MaSP, sp.TenSP, COUNT(*) AS SoHoaDon, SUM(ct.SoLuong) AS SoLuongBan, SUM(ct.ThanhTien) AS DoanhSo
FROM dbo.ChiTietHoaDon ct
JOIN dbo.HoaDon h   ON h.MaHoaDon = ct.MaHoaDon
JOIN dbo.SanPham sp ON sp.MaSP = ct.MaSP
WHERE h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
  AND h.NgayLap >= DATEADD(DAY, -90, CAST(SYSDATETIME() AS DATE))
GROUP BY sp.MaSP, sp.TenSP
HAVING SUM(ct.SoLuong) >= 3000 AND SUM(ct.ThanhTien) > 50000000000
ORDER BY DoanhSo DESC;
GO

-- Q06. Danh mục nào có doanh số cao hơn mức trung bình của các danh mục có bán hàng?
-- Kỹ thuật: CTE + GROUP BY + HAVING so sánh với truy vấn con
WITH BanTheoDanhMuc AS (
    SELECT sp.MaDanhMuc, ct.ThanhTien
    FROM dbo.ChiTietHoaDon ct
    JOIN dbo.HoaDon h   ON h.MaHoaDon = ct.MaHoaDon AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
    JOIN dbo.SanPham sp ON sp.MaSP = ct.MaSP
)
SELECT dm.MaDanhMuc, dm.TenDanhMuc, SUM(b.ThanhTien) AS DoanhSo
FROM BanTheoDanhMuc b
JOIN dbo.DanhMucSanPham dm ON dm.MaDanhMuc = b.MaDanhMuc
GROUP BY dm.MaDanhMuc, dm.TenDanhMuc
HAVING SUM(b.ThanhTien) > (SELECT SUM(ThanhTien) / COUNT(DISTINCT MaDanhMuc) FROM BanTheoDanhMuc)
ORDER BY DoanhSo DESC;
GO

-- Q07. Doanh số từng kho, cộng dồn theo chi nhánh và toàn hệ thống trong cùng một bảng.
-- Kỹ thuật: GROUP BY ROLLUP + GROUPING()
SELECT CASE WHEN GROUPING(k.MaChiNhanh) = 1 THEN N'TOÀN HỆ THỐNG' ELSE k.MaChiNhanh END AS ChiNhanh,
       CASE WHEN GROUPING(k.MaChiNhanh) = 1 THEN N''
            WHEN GROUPING(k.MaKho) = 1 THEN N'Cộng chi nhánh' ELSE k.MaKho END AS Kho,
       COUNT(*) AS SoHoaDon, SUM(h.TongTien) AS DoanhSo
FROM dbo.HoaDon h
JOIN dbo.Kho k ON k.MaKho = h.MaKho
WHERE h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
GROUP BY ROLLUP (k.MaChiNhanh, k.MaKho)
ORDER BY GROUPING(k.MaChiNhanh), k.MaChiNhanh, GROUPING(k.MaKho), k.MaKho;
GO

-- Q08. Sản phẩm nào có giá bán cao hơn giá trung bình của CHÍNH danh mục chứa nó?
-- Kỹ thuật: truy vấn con tương quan trong WHERE
SELECT sp.MaSP, sp.TenSP, sp.MaDanhMuc, g.GiaBan
FROM dbo.SanPham sp
JOIN dbo.GiaBan g ON g.MaSP = sp.MaSP
WHERE g.GiaBan > (SELECT AVG(g2.GiaBan)
                  FROM dbo.SanPham sp2
                  JOIN dbo.GiaBan g2 ON g2.MaSP = sp2.MaSP
                  WHERE sp2.MaDanhMuc = sp.MaDanhMuc)          -- phụ thuộc dòng bên ngoài
ORDER BY sp.MaDanhMuc, g.GiaBan DESC;
GO

-- Q09. Mỗi khách hàng: lần mua gần nhất, số hóa đơn. Lấy 20 khách lâu chưa quay lại nhất.
-- Kỹ thuật: truy vấn con tương quan trong SELECT; EXISTS để loại khách chưa từng mua
SELECT TOP (20) kh.MaKH, kh.HoTen, kh.SoDienThoai,
       (SELECT MAX(h.NgayLap) FROM dbo.HoaDon h
        WHERE h.MaKH = kh.MaKH AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')) AS LanMuaCuoi,
       (SELECT COUNT(*) FROM dbo.HoaDon h
        WHERE h.MaKH = kh.MaKH AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')) AS SoHoaDon
FROM dbo.KhachHang kh
WHERE EXISTS (SELECT 1 FROM dbo.HoaDon h
              WHERE h.MaKH = kh.MaKH AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA'))
ORDER BY LanMuaCuoi, kh.MaKH;
GO

-- Q10. Hàng tồn đọng: sản phẩm còn tồn tại kho nhưng 90 ngày qua kho đó không bán được cái nào.
-- Kỹ thuật: NOT EXISTS (tương quan theo cả sản phẩm và kho)
SELECT t.MaKho, t.MaSP, sp.TenSP, t.SoLuongTon
FROM dbo.TonKho t
JOIN dbo.SanPham sp ON sp.MaSP = t.MaSP
WHERE t.SoLuongTon > 0
  AND NOT EXISTS (SELECT 1 FROM dbo.GiaoDichTonKho g
                  WHERE g.MaSP = t.MaSP AND g.MaKho = t.MaKho AND g.LoaiGiaoDich = N'BAN_HANG'
                    AND g.NgayGiaoDich >= DATEADD(DAY, -90, CAST(SYSDATETIME() AS DATE)))
ORDER BY t.SoLuongTon DESC, t.MaKho, t.MaSP;
GO

-- Q11. Sản phẩm nào đã bán được ở TẤT CẢ các chi nhánh đang hoạt động?
-- Kỹ thuật: phép chia quan hệ bằng NOT EXISTS lồng nhau ("không có chi nhánh nào mà sản phẩm chưa bán ở đó")
SELECT sp.MaSP, sp.TenSP
FROM dbo.SanPham sp
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.ChiNhanh cn
    WHERE cn.TrangThai = 1
      AND NOT EXISTS (
          SELECT 1 FROM dbo.ChiTietHoaDon ct
          JOIN dbo.HoaDon h ON h.MaHoaDon = ct.MaHoaDon
          JOIN dbo.Kho k    ON k.MaKho = h.MaKho
          WHERE ct.MaSP = sp.MaSP AND k.MaChiNhanh = cn.MaChiNhanh
            AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')))
ORDER BY sp.MaSP;
GO

-- Q12. Trong 7 ngày qua, khách hàng nào đã mua ĐỦ mọi sản phẩm đang kinh doanh thuộc danh mục Laptop?
-- Kỹ thuật: phép chia quan hệ bằng đếm: GROUP BY + HAVING COUNT(DISTINCT ...) = tổng số sản phẩm cần có
WITH CanCo AS (
    SELECT sp.MaSP
    FROM dbo.SanPham sp
    JOIN dbo.DanhMucSanPham dm ON dm.MaDanhMuc = sp.MaDanhMuc
    WHERE dm.TenDanhMuc = N'Laptop' AND sp.TrangThai = 1
)
SELECT kh.MaKH, kh.HoTen, COUNT(DISTINCT ct.MaSP) AS SoMauLaptopDaMua
FROM dbo.KhachHang kh
JOIN dbo.HoaDon h         ON h.MaKH = kh.MaKH AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
                         AND h.NgayLap >= DATEADD(DAY, -7, CAST(SYSDATETIME() AS DATE))
JOIN dbo.ChiTietHoaDon ct ON ct.MaHoaDon = h.MaHoaDon
JOIN CanCo c              ON c.MaSP = ct.MaSP
GROUP BY kh.MaKH, kh.HoTen
HAVING COUNT(DISTINCT ct.MaSP) = (SELECT COUNT(*) FROM CanCo)
ORDER BY kh.MaKH;
GO

-- Q13. Cây danh mục sản phẩm: cấp, đường dẫn đầy đủ từ gốc của từng danh mục.
-- Kỹ thuật: CTE ĐỆ QUY trên DanhMucSanPham.MaDanhMucCha (chạy đúng với số cấp bất kỳ)
WITH CayDanhMuc AS (
    SELECT MaDanhMuc, TenDanhMuc, MaDanhMucCha, 1 AS Cap,
           CAST(TenDanhMuc AS NVARCHAR(1000)) AS DuongDan
    FROM dbo.DanhMucSanPham
    WHERE MaDanhMucCha IS NULL                                  -- thành viên neo: danh mục gốc
    UNION ALL
    SELECT con.MaDanhMuc, con.TenDanhMuc, con.MaDanhMucCha, cha.Cap + 1,
           CAST(cha.DuongDan + N' > ' + con.TenDanhMuc AS NVARCHAR(1000))
    FROM dbo.DanhMucSanPham con
    JOIN CayDanhMuc cha ON cha.MaDanhMuc = con.MaDanhMucCha     -- thành viên đệ quy: danh mục con
)
SELECT Cap, REPLICATE(N'    ', Cap - 1) + TenDanhMuc AS CayDanhMuc, MaDanhMuc, MaDanhMucCha, DuongDan
FROM CayDanhMuc
ORDER BY DuongDan;
GO

-- Q14. Doanh số của MỖI danh mục, tính gộp cả mọi danh mục con cháu bên dưới.
-- Kỹ thuật: CTE ĐỆ QUY sinh cặp (tổ tiên, hậu duệ) + LEFT JOIN + GROUP BY
WITH ToTien AS (
    SELECT MaDanhMuc AS MaGoc, MaDanhMuc AS MaHauDue FROM dbo.DanhMucSanPham
    UNION ALL
    SELECT t.MaGoc, con.MaDanhMuc
    FROM ToTien t
    JOIN dbo.DanhMucSanPham con ON con.MaDanhMucCha = t.MaHauDue
), BanTheoDanhMuc AS (
    SELECT sp.MaDanhMuc, SUM(ct.SoLuong) AS SoLuong, SUM(ct.ThanhTien) AS DoanhSo
    FROM dbo.ChiTietHoaDon ct
    JOIN dbo.HoaDon h   ON h.MaHoaDon = ct.MaHoaDon AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
    JOIN dbo.SanPham sp ON sp.MaSP = ct.MaSP
    GROUP BY sp.MaDanhMuc
)
SELECT dm.MaDanhMuc, dm.TenDanhMuc, dm.MaDanhMucCha, COUNT(*) - 1 AS SoDanhMucConChau,
       ISNULL(SUM(b.SoLuong), 0) AS SoLuongBan, ISNULL(SUM(b.DoanhSo), 0) AS DoanhSoGomCaCon
FROM ToTien t
JOIN dbo.DanhMucSanPham dm  ON dm.MaDanhMuc = t.MaGoc
LEFT JOIN BanTheoDanhMuc b  ON b.MaDanhMuc = t.MaHauDue
GROUP BY dm.MaDanhMuc, dm.TenDanhMuc, dm.MaDanhMucCha
ORDER BY ISNULL(dm.MaDanhMucCha, dm.MaDanhMuc), dm.MaDanhMucCha, dm.MaDanhMuc;
GO

-- Q15. Doanh số KHO01 từng ngày trong 14 ngày gần nhất; ngày không bán được vẫn hiện, ghi 0.
-- Kỹ thuật: CTE đệ quy sinh lịch ngày + LEFT OUTER JOIN (điều kiện lọc đặt ở ON, không đặt ở WHERE)
WITH Lich AS (
    SELECT DATEADD(DAY, -13, CAST(SYSDATETIME() AS DATE)) AS Ngay
    UNION ALL
    SELECT DATEADD(DAY, 1, Ngay) FROM Lich WHERE Ngay < CAST(SYSDATETIME() AS DATE)
)
SELECT l.Ngay, COUNT(h.MaHoaDon) AS SoHoaDon, ISNULL(SUM(h.TongTien), 0) AS DoanhSo
FROM Lich l
LEFT JOIN dbo.HoaDon h ON h.NgayLap >= l.Ngay AND h.NgayLap < DATEADD(DAY, 1, l.Ngay)
                      AND h.MaKho = N'KHO01' AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
GROUP BY l.Ngay
ORDER BY l.Ngay;
GO

-- Q16. Ba sản phẩm bán chạy nhất của từng kho (đồng hạng thì lấy cả).
-- Kỹ thuật: window function DENSE_RANK() OVER (PARTITION BY ... ORDER BY ...)
WITH BanTheoKho AS (
    SELECT h.MaKho, ct.MaSP, SUM(ct.SoLuong) AS SoLuongBan
    FROM dbo.HoaDon h
    JOIN dbo.ChiTietHoaDon ct ON ct.MaHoaDon = h.MaHoaDon
    WHERE h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
    GROUP BY h.MaKho, ct.MaSP
), XepHang AS (
    SELECT MaKho, MaSP, SoLuongBan,
           DENSE_RANK() OVER (PARTITION BY MaKho ORDER BY SoLuongBan DESC) AS Hang
    FROM BanTheoKho
)
SELECT x.MaKho, x.Hang, x.MaSP, sp.TenSP, x.SoLuongBan
FROM XepHang x
JOIN dbo.SanPham sp ON sp.MaSP = x.MaSP
WHERE x.Hang <= 3
ORDER BY x.MaKho, x.Hang, x.MaSP;
GO

-- Q17. Doanh số từng tháng tăng hay giảm bao nhiêu % so với tháng trước?
-- (Tháng đầu và tháng hiện tại có thể chưa đủ ngày nên % chỉ để tham khảo.)
-- Kỹ thuật: window function LAG()
WITH TheoThang AS (
    SELECT DATEFROMPARTS(YEAR(NgayLap), MONTH(NgayLap), 1) AS Thang, SUM(TongTien) AS DoanhSo
    FROM dbo.HoaDon
    WHERE TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
    GROUP BY DATEFROMPARTS(YEAR(NgayLap), MONTH(NgayLap), 1)
)
SELECT Thang, DoanhSo,
       LAG(DoanhSo) OVER (ORDER BY Thang) AS DoanhSoThangTruoc,
       CAST(100.0 * (DoanhSo - LAG(DoanhSo) OVER (ORDER BY Thang))
            / NULLIF(LAG(DoanhSo) OVER (ORDER BY Thang), 0) AS DECIMAL(9,1)) AS PhanTramThayDoi
FROM TheoThang
ORDER BY Thang;
GO

-- Q18. Phân loại ABC: nhóm A tạo 80% doanh số đầu, B là 15% tiếp theo, C là phần còn lại.
-- Kỹ thuật: window function SUM() OVER (ORDER BY ... ROWS ...) cộng dồn và SUM() OVER () tính tổng
WITH BanTheoSP AS (
    SELECT ct.MaSP, SUM(ct.ThanhTien) AS DoanhSo
    FROM dbo.ChiTietHoaDon ct
    JOIN dbo.HoaDon h ON h.MaHoaDon = ct.MaHoaDon AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
    GROUP BY ct.MaSP
), CongDon AS (
    SELECT MaSP, DoanhSo, SUM(DoanhSo) OVER () AS Tong,
           SUM(DoanhSo) OVER (ORDER BY DoanhSo DESC, MaSP ROWS UNBOUNDED PRECEDING) AS LuyKe
    FROM BanTheoSP
)
SELECT c.MaSP, sp.TenSP, c.DoanhSo, CAST(100.0 * c.LuyKe / c.Tong AS DECIMAL(5,1)) AS PhanTramLuyKe,
       CASE WHEN c.LuyKe - c.DoanhSo < 0.80 * c.Tong THEN N'A'
            WHEN c.LuyKe - c.DoanhSo < 0.95 * c.Tong THEN N'B' ELSE N'C' END AS Nhom
FROM CongDon c
JOIN dbo.SanPham sp ON sp.MaSP = c.MaSP
ORDER BY c.DoanhSo DESC, c.MaSP;
GO

-- Q19. Thẻ kho SP002 tại KHO01: 30 giao dịch gần nhất, tồn tự cộng dồn có khớp SoDuSau đã ghi sổ không?
-- Kỹ thuật: window function SUM() OVER cộng dồn (tính trên TOÀN BỘ sổ trước, lấy 30 dòng cuối sau)
WITH TheKho AS (
    SELECT MaGiaoDich, NgayGiaoDich, LoaiGiaoDich, MaChungTu, SoLuongThayDoi, SoDuSau,
           SUM(SoLuongThayDoi) OVER (ORDER BY NgayGiaoDich, MaGiaoDich ROWS UNBOUNDED PRECEDING) AS TonTinhLai
    FROM dbo.GiaoDichTonKho
    WHERE MaSP = N'SP002' AND MaKho = N'KHO01'
)
SELECT TOP (30) NgayGiaoDich, LoaiGiaoDich, MaChungTu, SoLuongThayDoi, SoDuSau, TonTinhLai,
       CASE WHEN SoDuSau = TonTinhLai THEN N'Khớp' ELSE N'LỆCH' END AS DoiChieu
FROM TheKho
ORDER BY NgayGiaoDich DESC, MaGiaoDich DESC;
GO

-- Q20. Doanh số từng tháng, mỗi chi nhánh một cột.
-- Kỹ thuật: PIVOT
SELECT Thang, ISNULL([CN01], 0) AS CN01, ISNULL([CN02], 0) AS CN02, ISNULL([CN03], 0) AS CN03
FROM (SELECT DATEFROMPARTS(YEAR(h.NgayLap), MONTH(h.NgayLap), 1) AS Thang, k.MaChiNhanh, h.TongTien
      FROM dbo.HoaDon h
      JOIN dbo.Kho k ON k.MaKho = h.MaKho
      WHERE h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')) nguon
PIVOT (SUM(TongTien) FOR MaChiNhanh IN ([CN01], [CN02], [CN03])) p
ORDER BY Thang;
GO
