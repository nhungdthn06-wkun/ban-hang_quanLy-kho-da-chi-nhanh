-- ============================================================================
-- V4__seed_giao_dich.sql  |  Dữ liệu giao dịch mẫu & hiệu năng (105.000+ dòng)
-- Thứ tự chạy: chạy SAU V1__schema.sql và V3__seed_danh_muc.sql; chạy TRƯỚC khi
--              bật trigger tính tổng tiền/tồn kho. Chạy lại được nhiều lần.
-- ============================================================================
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.HoaDon WHERE SoHoaDon = N'HD000001')
BEGIN

BEGIN TRANSACTION;

-- Lấy mã nhân viên và mã danh mục lá theo tên (không gán cứng IDENTITY)
DECLARE @Admin  INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'admin');
DECLARE @NvKho1 INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'kho01.nv');
DECLARE @QlKho1 INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'kho01.ql');
DECLARE @NvBh1  INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'bh01.nv');
DECLARE @NvKho2 INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'kho02.nv');
DECLARE @QlKho2 INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'kho02.ql');
DECLARE @NvBh2  INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'bh02.nv');
DECLARE @NvKho3 INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'kho03.nv');
DECLARE @QlKho3 INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'kho03.ql');
DECLARE @NvBh3  INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'bh03.nv');
DECLARE @QlCn1  INT = (SELECT MaNV FROM dbo.TaiKhoan WHERE TenDangNhap = N'cn01.ql');

DECLARE @DmDT   INT = (SELECT MaDanhMuc FROM dbo.DanhMucSanPham WHERE TenDanhMuc = N'Điện thoại');
DECLARE @DmLap  INT = (SELECT MaDanhMuc FROM dbo.DanhMucSanPham WHERE TenDanhMuc = N'Laptop');
DECLARE @DmBep  INT = (SELECT MaDanhMuc FROM dbo.DanhMucSanPham WHERE TenDanhMuc = N'Đồ bếp');
DECLARE @DmVS   INT = (SELECT MaDanhMuc FROM dbo.DanhMucSanPham WHERE TenDanhMuc = N'Đồ vệ sinh');

-- Mốc thời gian neo theo ngày hiện tại để báo cáo và hàng chậm luân chuyển (> 90 ngày) luôn đúng khi demo
DECLARE @HomNay        DATETIME2(0) = CAST(CAST(GETDATE() AS DATE) AS DATETIME2(0));
DECLARE @NgayBatDauHD  DATETIME2(0) = DATEADD(DAY, -245, @HomNay);

-- Bảng đếm 1..35.000 hỗ trợ sinh 35.000 hóa đơn
SELECT TOP (35000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS So
INTO #Dem
FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b;

ALTER TABLE #Dem ALTER COLUMN So INT NOT NULL;
ALTER TABLE #Dem ADD PRIMARY KEY (So);

-- 1. Sản phẩm (SP001..SP018 bán thường xuyên, SP019..SP020 chậm luân chuyển, SP_DEMO tồn cuối = 15) và Giá bán
INSERT INTO dbo.SanPham (MaSP, TenSP, MaDanhMuc, MaDVT) VALUES
    (N'SP001',   N'Điện thoại Galaxy A55 5G',                       @DmDT,  N'CAI'),
    (N'SP002',   N'Điện thoại iPhone 15 128GB',                     @DmDT,  N'CAI'),
    (N'SP003',   N'Điện thoại Xiaomi Redmi Note 13',                @DmDT,  N'CAI'),
    (N'SP004',   N'Điện thoại OPPO Reno 11F',                       @DmDT,  N'CAI'),
    (N'SP005',   N'Điện thoại Vivo V30e',                           @DmDT,  N'CAI'),
    (N'SP006',   N'Laptop Dell Inspiron 15',                        @DmLap, N'CAI'),
    (N'SP007',   N'Laptop ASUS VivoBook 14',                        @DmLap, N'CAI'),
    (N'SP008',   N'Laptop Lenovo IdeaPad Slim 5',                   @DmLap, N'CAI'),
    (N'SP009',   N'Laptop HP Pavilion 15',                          @DmLap, N'CAI'),
    (N'SP010',   N'Laptop MacBook Air M2',                          @DmLap, N'CAI'),
    (N'SP011',   N'Nồi cơm điện Sharp 1.8L',                        @DmBep, N'CAI'),
    (N'SP012',   N'Nồi chiên không dầu Philips 5L',                 @DmBep, N'CAI'),
    (N'SP013',   N'Ấm siêu tốc Sunhouse 1.7L',                      @DmBep, N'CAI'),
    (N'SP014',   N'Máy xay sinh tố Panasonic',                      @DmBep, N'CAI'),
    (N'SP015',   N'Bộ nồi inox 3 đáy Elmich',                       @DmBep, N'HOP'),
    (N'SP016',   N'Máy hút bụi cầm tay Xiaomi',                     @DmVS,  N'CAI'),
    (N'SP017',   N'Robot hút bụi Roborock Q7',                      @DmVS,  N'CAI'),
    (N'SP018',   N'Nước lau sàn Sunlight 3.6L',                     @DmVS,  N'LIT'),
    (N'SP019',   N'Bộ cây lau nhà thông minh 360',                  @DmVS,  N'HOP'),
    (N'SP020',   N'Thùng 6 chai nước tẩy đa năng',                  @DmVS,  N'THUNG'),
    (N'SP_DEMO', N'Điện thoại iPhone 16 Pro Max (Demo tồn cuối)',   @DmDT,  N'CAI');

INSERT INTO dbo.GiaBan (MaSP, GiaBan, NguoiCapNhat) VALUES
    (N'SP001',  9490000.00, @Admin), (N'SP002', 19490000.00, @Admin),
    (N'SP003',  4790000.00, @Admin), (N'SP004',  8690000.00, @Admin),
    (N'SP005',  9990000.00, @Admin), (N'SP006', 14990000.00, @Admin),
    (N'SP007', 12490000.00, @Admin), (N'SP008', 16290000.00, @Admin),
    (N'SP009', 15790000.00, @Admin), (N'SP010', 23990000.00, @Admin),
    (N'SP011',   990000.00, @Admin), (N'SP012',  2490000.00, @Admin),
    (N'SP013',   350000.00, @Admin), (N'SP014',  1190000.00, @Admin),
    (N'SP015',  1650000.00, @Admin), (N'SP016',  1890000.00, @Admin),
    (N'SP017',  7990000.00, @Admin), (N'SP018',   145000.00, @Admin),
    (N'SP019',   420000.00, @Admin), (N'SP020',   540000.00, @Admin),
    (N'SP_DEMO', 32990000.00, @Admin);

-- 2. Đối tác mua sỉ B2B (100 đối tác tự sinh + 6 đối tác mặc định từ V3 = 106 đối tác)
INSERT INTO dbo.KhachHang (LoaiDonVi, TenDoiTac, NguoiLienHe, SoDienThoai, Email, DiaChi)
SELECT CHOOSE(((So - 1) % 6) + 1, N'CHUOI_BAN_LE', N'SIEU_THI', N'TTTM', N'DAI_LY', N'KHO_NHO', N'DOANH_NGHIEP'),
       CONCAT(
           CHOOSE(((So - 1) % 6) + 1, N'Chuỗi ', N'Siêu thị ', N'TTTM ', N'Đại lý ', N'Kho sỉ ', N'Công ty '),
           CHOOSE(((So - 1) / 6) % 10 + 1, N'Minh Anh ', N'Hoàng Long ', N'Thịnh Vượng ', N'Phú Quý ', N'An Khang ', N'Thành Đạt ', N'Việt Tiến ', N'Hòa Phát ', N'Nam Á ', N'Đông Dương '),
           N'CN ', RIGHT(N'000' + CAST(So AS NVARCHAR(3)), 3)
       ),
       CONCAT(
           CHOOSE(((So - 1) % 10) + 1, N'Nguyễn', N'Trần', N'Lê', N'Phạm', N'Hoàng', N'Vũ', N'Đặng', N'Bùi', N'Ngô', N'Đỗ'), N' ',
           CHOOSE(((So - 1) / 10) + 1, N'Văn An', N'Thị Bình', N'Minh Cường', N'Thu Dung', N'Quốc Đạt', N'Thanh Hà', N'Ngọc Huy', N'Anh Khoa', N'Hoàng Long', N'Phương Mai')
       ),
       CONCAT(N'0901', RIGHT(N'000000' + CAST(So AS NVARCHAR(6)), 6)),
       CONCAT(N'doitac', RIGHT(N'000' + CAST(So AS NVARCHAR(3)), 3), N'@b2b.vn'),
       CONCAT(N'Số ', So, N' Khu Thương Mại / Phân Phối')
FROM #Dem
WHERE So <= 100;

SELECT ROW_NUMBER() OVER (ORDER BY MaKH) AS Stt, MaKH
INTO #KH
FROM dbo.KhachHang;

SELECT ROW_NUMBER() OVER (ORDER BY sp.MaSP) AS Stt, sp.MaSP, gb.GiaBan
INTO #SP_BanChay
FROM dbo.SanPham AS sp
JOIN dbo.GiaBan AS gb ON gb.MaSP = sp.MaSP
WHERE sp.MaSP BETWEEN N'SP001' AND N'SP018';

SELECT ROW_NUMBER() OVER (ORDER BY sp.MaSP) AS Stt, sp.MaSP, gb.GiaBan
INTO #SP_Cham
FROM dbo.SanPham AS sp
JOIN dbo.GiaBan AS gb ON gb.MaSP = sp.MaSP
WHERE sp.MaSP IN (N'SP019', N'SP020');

DECLARE @TongKH      INT = (SELECT COUNT(*) FROM #KH);
DECLARE @TongBanChay INT = (SELECT COUNT(*) FROM #SP_BanChay);
DECLARE @TongCham    INT = (SELECT COUNT(*) FROM #SP_Cham);

-- 3. Phiếu nhập ban đầu (6 phiếu nhập hàng thường + 1 phiếu nhập đúng 15 cái SP_DEMO tại KHO01)
INSERT INTO dbo.PhieuNhap (SoChungTu, MaKho, MaNCC, NguoiLap, NguoiDuyet, TrangThai, NgayLap, NgayDuyet) VALUES
    (N'PN001',   N'KHO01', N'NCC01', @NvKho1, @QlKho1, N'HOAN_TAT', DATEADD(DAY, -254, @HomNay), DATEADD(DAY, -253, @HomNay)),
    (N'PN002',   N'KHO02', N'NCC01', @NvKho1, @QlKho1, N'HOAN_TAT', DATEADD(DAY, -253, @HomNay), DATEADD(DAY, -252, @HomNay)),
    (N'PN003',   N'KHO03', N'NCC02', @NvKho2, @QlKho2, N'HOAN_TAT', DATEADD(DAY, -252, @HomNay), DATEADD(DAY, -251, @HomNay)),
    (N'PN004',   N'KHO04', N'NCC02', @NvKho2, @QlKho2, N'HOAN_TAT', DATEADD(DAY, -251, @HomNay), DATEADD(DAY, -250, @HomNay)),
    (N'PN005',   N'KHO05', N'NCC03', @NvKho3, @QlKho3, N'HOAN_TAT', DATEADD(DAY, -250, @HomNay), DATEADD(DAY, -249, @HomNay)),
    (N'PN006',   N'KHO06', N'NCC03', @NvKho3, @QlKho3, N'HOAN_TAT', DATEADD(DAY, -249, @HomNay), DATEADD(DAY, -248, @HomNay)),
    (N'PN_DEMO', N'KHO01', N'NCC01', @NvKho1, @QlKho1, N'HOAN_TAT', DATEADD(DAY, -247, @HomNay), DATEADD(DAY, -246, @HomNay));

INSERT INTO dbo.ChiTietPhieuNhap (MaPhieuNhap, MaSP, SoLuong, DonGiaNhap)
SELECT pn.MaPhieuNhap, sp.MaSP, 25000.000, CAST(gb.GiaBan * 0.70 AS DECIMAL(18,2))
FROM dbo.PhieuNhap AS pn
CROSS JOIN dbo.SanPham AS sp
JOIN dbo.GiaBan AS gb ON gb.MaSP = sp.MaSP
WHERE pn.SoChungTu <> N'PN_DEMO'
  AND sp.MaSP <> N'SP_DEMO';

INSERT INTO dbo.ChiTietPhieuNhap (MaPhieuNhap, MaSP, SoLuong, DonGiaNhap)
SELECT pn.MaPhieuNhap, N'SP_DEMO', 15.000, CAST(32990000.00 * 0.70 AS DECIMAL(18,2))
FROM dbo.PhieuNhap AS pn
WHERE pn.SoChungTu = N'PN_DEMO';

-- Khởi tạo tồn kho ban đầu từ phiếu nhập (121 dòng)
INSERT INTO dbo.TonKho (MaSP, MaKho, SoLuongTon)
SELECT ct.MaSP, pn.MaKho, SUM(ct.SoLuong)
FROM dbo.ChiTietPhieuNhap AS ct
JOIN dbo.PhieuNhap AS pn ON pn.MaPhieuNhap = ct.MaPhieuNhap
GROUP BY ct.MaSP, pn.MaKho;

-- 4. Hóa đơn bán hàng (35.000 hóa đơn trải đều 245 ngày gần đây tới sát ngày hiện tại)
INSERT INTO dbo.HoaDon (SoHoaDon, MaKho, MaKH, NguoiLap, TrangThai, NgayLap, NgayThanhToan, HinhThucThanhToan)
SELECT CONCAT(N'HD', RIGHT(N'000000' + CAST(d.So AS NVARCHAR(6)), 6)),
       CHOOSE(((d.So - 1) % 6) + 1, N'KHO01', N'KHO02', N'KHO03', N'KHO04', N'KHO05', N'KHO06'),
       kh.MaKH,
       CASE ((d.So - 1) % 6) + 1
           WHEN 1 THEN @NvBh1 WHEN 2 THEN @NvBh1
           WHEN 3 THEN @NvBh2 WHEN 4 THEN @NvBh2
           ELSE @NvBh3
       END,
       N'HOAN_TAT',
       DATEADD(MINUTE, d.So * 10, @NgayBatDauHD),
       DATEADD(MINUTE, d.So * 10, @NgayBatDauHD),
       CHOOSE((d.So % 3) + 1, N'TIEN_MAT', N'CHUYEN_KHOAN', N'THE')
FROM #Dem AS d
JOIN #KH AS kh ON kh.Stt = ((d.So - 1) % @TongKH) + 1;

-- 5. Chi tiết hóa đơn (3 dòng/hóa đơn = 105.000 dòng; SP019..SP020 chỉ bán ở 5.000 hóa đơn đầu -> chậm luân chuyển > 200 ngày)
INSERT INTO dbo.ChiTietHoaDon (MaHoaDon, MaSP, SoLuong, DonGiaGoc, TyLeChietKhau, DonGiaBan)
SELECT hd.MaHoaDon, sp.MaSP, CAST(((d.So - 1) % 3) + 1 AS DECIMAL(18,3)), sp.GiaBan, 0, sp.GiaBan
FROM #Dem AS d
JOIN dbo.HoaDon AS hd ON hd.SoHoaDon = CONCAT(N'HD', RIGHT(N'000000' + CAST(d.So AS NVARCHAR(6)), 6))
JOIN #SP_BanChay AS sp ON sp.Stt = ((d.So - 1) % @TongBanChay) + 1;

INSERT INTO dbo.ChiTietHoaDon (MaHoaDon, MaSP, SoLuong, DonGiaGoc, TyLeChietKhau, DonGiaBan)
SELECT hd.MaHoaDon, sp.MaSP, CAST((d.So % 3) + 1 AS DECIMAL(18,3)), sp.GiaBan, 0, sp.GiaBan
FROM #Dem AS d
JOIN dbo.HoaDon AS hd ON hd.SoHoaDon = CONCAT(N'HD', RIGHT(N'000000' + CAST(d.So AS NVARCHAR(6)), 6))
JOIN #SP_BanChay AS sp ON sp.Stt = (d.So % @TongBanChay) + 1;

INSERT INTO dbo.ChiTietHoaDon (MaHoaDon, MaSP, SoLuong, DonGiaGoc, TyLeChietKhau, DonGiaBan)
SELECT hd.MaHoaDon, sp.MaSP, CAST(((d.So + 1) % 3) + 1 AS DECIMAL(18,3)), sp.GiaBan, 0, sp.GiaBan
FROM #Dem AS d
JOIN dbo.HoaDon AS hd ON hd.SoHoaDon = CONCAT(N'HD', RIGHT(N'000000' + CAST(d.So AS NVARCHAR(6)), 6))
JOIN #SP_Cham AS sp ON sp.Stt = ((d.So - 1) % @TongCham) + 1
WHERE d.So <= 5000;

INSERT INTO dbo.ChiTietHoaDon (MaHoaDon, MaSP, SoLuong, DonGiaGoc, TyLeChietKhau, DonGiaBan)
SELECT hd.MaHoaDon, sp.MaSP, CAST(((d.So + 1) % 3) + 1 AS DECIMAL(18,3)), sp.GiaBan, 0, sp.GiaBan
FROM #Dem AS d
JOIN dbo.HoaDon AS hd ON hd.SoHoaDon = CONCAT(N'HD', RIGHT(N'000000' + CAST(d.So AS NVARCHAR(6)), 6))
JOIN #SP_BanChay AS sp ON sp.Stt = ((d.So + 1) % @TongBanChay) + 1
WHERE d.So > 5000;

-- 6. Phiếu điều chuyển mẫu (DC001/DC002 chưa hoàn tất; DC003 HOAN_TAT có đủ NguoiLap kho xuất, NguoiDuyet kho xuất, NguoiXacNhan QL kho nhận)
INSERT INTO dbo.PhieuDieuChuyen (SoChungTu, MaKhoXuat, MaKhoNhan, NguoiLap, NguoiDuyet, NguoiXacNhan, TrangThai, NgayLap, NgayDuyet, NgayXuat, NgayNhan) VALUES
    (N'DC001', N'KHO01', N'KHO03', @NvKho1, NULL,    NULL,    N'CHO_DUYET', DATEADD(DAY, -3,  @HomNay), NULL, NULL, NULL),
    (N'DC002', N'KHO05', N'KHO01', @NvKho3, @QlKho3, NULL,    N'DA_DUYET',  DATEADD(DAY, -2,  @HomNay), DATEADD(HOUR, 2, DATEADD(DAY, -2, @HomNay)), NULL, NULL),
    (N'DC003', N'KHO01', N'KHO03', @NvKho1, @QlKho1, @QlKho2, N'HOAN_TAT',  DATEADD(DAY, -30, @HomNay), DATEADD(HOUR, 2, DATEADD(DAY, -30, @HomNay)), DATEADD(MINUTE, 245, DATEADD(DAY, -30, @HomNay)), DATEADD(MINUTE, 545, DATEADD(DAY, -28, @HomNay)));

INSERT INTO dbo.ChiTietDieuChuyen (MaPhieuDC, MaSP, SoLuongXuat, SoLuongNhan)
SELECT dc.MaPhieuDC,
       CASE dc.SoChungTu
           WHEN N'DC001' THEN N'SP001'
           WHEN N'DC002' THEN N'SP002'
           ELSE N'SP003'
       END,
       10.000,
       CASE WHEN dc.TrangThai = N'HOAN_TAT' THEN 10.000 ELSE NULL END
FROM dbo.PhieuDieuChuyen AS dc
WHERE dc.SoChungTu IN (N'DC001', N'DC002', N'DC003');

-- 7. Cập nhật tổng tiền hóa đơn và tồn kho theo cả bán hàng lẫn điều chuyển hoàn tất
UPDATE hd
SET hd.TongTien = ct.TongTien
FROM dbo.HoaDon AS hd
JOIN (SELECT MaHoaDon, SUM(ThanhTien) AS TongTien FROM dbo.ChiTietHoaDon GROUP BY MaHoaDon) AS ct
     ON ct.MaHoaDon = hd.MaHoaDon;

UPDATE tk
SET tk.SoLuongTon = tk.SoLuongTon - daBan.TongBan
FROM dbo.TonKho AS tk
JOIN (
    SELECT hd.MaKho, ct.MaSP, SUM(ct.SoLuong) AS TongBan
    FROM dbo.ChiTietHoaDon AS ct
    JOIN dbo.HoaDon AS hd ON hd.MaHoaDon = ct.MaHoaDon
    GROUP BY hd.MaKho, ct.MaSP
) AS daBan ON daBan.MaKho = tk.MaKho AND daBan.MaSP = tk.MaSP;

UPDATE tk
SET tk.SoLuongTon = tk.SoLuongTon - ctdc.SoLuongXuat
FROM dbo.TonKho AS tk
JOIN dbo.PhieuDieuChuyen AS dc ON dc.MaKhoXuat = tk.MaKho
JOIN dbo.ChiTietDieuChuyen AS ctdc ON ctdc.MaPhieuDC = dc.MaPhieuDC AND ctdc.MaSP = tk.MaSP
WHERE dc.TrangThai = N'HOAN_TAT';

UPDATE tk
SET tk.SoLuongTon = tk.SoLuongTon + ctdc.SoLuongNhan
FROM dbo.TonKho AS tk
JOIN dbo.PhieuDieuChuyen AS dc ON dc.MaKhoNhan = tk.MaKho
JOIN dbo.ChiTietDieuChuyen AS ctdc ON ctdc.MaPhieuDC = dc.MaPhieuDC AND ctdc.MaSP = tk.MaSP
WHERE dc.TrangThai = N'HOAN_TAT';

-- 8. Ghi sổ biến động tồn kho (NHAP + BAN_HANG + DIEU_CHUYEN_RA + DIEU_CHUYEN_VAO = 105.123 dòng)
INSERT INTO dbo.GiaoDichTonKho (NgayGiaoDich, MaSP, MaKho, LoaiGiaoDich, SoLuongThayDoi, SoDuSau, MaChungTu, NguoiThucHien)
SELECT t.NgayGD, t.MaSP, t.MaKho, t.LoaiGD, t.ThayDoi,
       SUM(t.ThayDoi) OVER (PARTITION BY t.MaSP, t.MaKho ORDER BY t.NgayGD, t.ThuTu ROWS UNBOUNDED PRECEDING),
       t.MaChungTu, t.NguoiTH
FROM (
    SELECT pn.NgayLap AS NgayGD, 0 AS ThuTu, ct.MaSP, pn.MaKho,
           N'NHAP' AS LoaiGD, ct.SoLuong AS ThayDoi, pn.SoChungTu AS MaChungTu, pn.NguoiLap AS NguoiTH
    FROM dbo.ChiTietPhieuNhap AS ct
    JOIN dbo.PhieuNhap AS pn ON pn.MaPhieuNhap = ct.MaPhieuNhap

    UNION ALL

    SELECT hd.NgayLap, hd.MaHoaDon, ct.MaSP, hd.MaKho,
           N'BAN_HANG', -ct.SoLuong, hd.SoHoaDon, hd.NguoiLap
    FROM dbo.ChiTietHoaDon AS ct
    JOIN dbo.HoaDon AS hd ON hd.MaHoaDon = ct.MaHoaDon

    UNION ALL

    SELECT dc.NgayXuat, -1, ctdc.MaSP, dc.MaKhoXuat,
           N'DIEU_CHUYEN_RA', -ctdc.SoLuongXuat, dc.SoChungTu, dc.NguoiDuyet
    FROM dbo.ChiTietDieuChuyen AS ctdc
    JOIN dbo.PhieuDieuChuyen AS dc ON dc.MaPhieuDC = ctdc.MaPhieuDC
    WHERE dc.TrangThai = N'HOAN_TAT'

    UNION ALL

    SELECT dc.NgayNhan, -2, ctdc.MaSP, dc.MaKhoNhan,
           N'DIEU_CHUYEN_VAO', ctdc.SoLuongNhan, dc.SoChungTu, dc.NguoiXacNhan
    FROM dbo.ChiTietDieuChuyen AS ctdc
    JOIN dbo.PhieuDieuChuyen AS dc ON dc.MaPhieuDC = ctdc.MaPhieuDC
    WHERE dc.TrangThai = N'HOAN_TAT'
) AS t;

-- 9. Dữ liệu mẫu cho các nghiệp vụ còn lại (trạng thái chưa hoàn tất để giữ TonKho khớp sổ 100%)
INSERT INTO dbo.PhieuXuat (SoChungTu, MaKho, LoaiXuat, MaNCC, NguoiLap, NguoiDuyet, TrangThai, NgayLap) VALUES
    (N'PX001', N'KHO01', N'HUY_HONG', NULL,     @NvKho1, NULL, N'CHO_DUYET', DATEADD(DAY, -3, @HomNay)),
    (N'PX002', N'KHO03', N'TRA_NCC',  N'NCC02', @NvKho2, NULL, N'NHAP',      DATEADD(DAY, -2, @HomNay));

INSERT INTO dbo.ChiTietPhieuXuat (MaPhieuXuat, MaSP, SoLuong)
SELECT px.MaPhieuXuat,
       CASE WHEN px.SoChungTu = N'PX001' THEN N'SP013' ELSE N'SP014' END,
       2.000
FROM dbo.PhieuXuat AS px
WHERE px.SoChungTu IN (N'PX001', N'PX002');

INSERT INTO dbo.PhieuKiemKe (SoChungTu, MaKho, NguoiLap, NguoiDuyet, TrangThai, NgayLap) VALUES
    (N'KK001', N'KHO01', @NvKho1, NULL, N'DANG_KIEM_KE', DATEADD(DAY, -2, @HomNay)),
    (N'KK002', N'KHO03', @NvKho2, NULL, N'CHO_DUYET',    DATEADD(DAY, -1, @HomNay));

INSERT INTO dbo.ChiTietKiemKe (MaPhieuKK, MaSP, SoLuongSo, SoLuongThucTe)
SELECT kk.MaPhieuKK,
       tk.MaSP,
       tk.SoLuongTon,
       CASE WHEN kk.SoChungTu = N'KK001' THEN NULL ELSE tk.SoLuongTon - 1.000 END
FROM dbo.PhieuKiemKe AS kk
JOIN dbo.TonKho AS tk ON tk.MaKho = kk.MaKho
WHERE kk.SoChungTu IN (N'KK001', N'KK002')
  AND tk.MaSP IN (N'SP001', N'SP002');

-- Yêu cầu đổi trả: HD035000 mới lập (~2 ngày) -> trong hạn 7 ngày; HD030001 lập ~37 ngày -> quá hạn (TU_CHOI)
DECLARE @MaHD_DoiTra INT = (SELECT MaHoaDon FROM dbo.HoaDon WHERE SoHoaDon = N'HD035000');
DECLARE @MaHD_Huy    INT = (SELECT MaHoaDon FROM dbo.HoaDon WHERE SoHoaDon = N'HD030001');

UPDATE dbo.HoaDon
SET TrangThai = N'CHO_DUYET_DOI_TRA'
WHERE MaHoaDon = @MaHD_DoiTra;

INSERT INTO dbo.YeuCauHuyDoiTra (MaHoaDon, LoaiYeuCau, NguoiYeuCau, NguoiDuyet, TrangThai, LyDo, NgayYeuCau, NgayDuyet) VALUES
    (@MaHD_DoiTra, N'DOI_TRA', @NvBh1, NULL,   N'CHO_DUYET', N'Sản phẩm lỗi kỹ thuật trong thời hạn 7 ngày', DATEADD(DAY, -1, @HomNay), NULL),
    (@MaHD_Huy,    N'HUY',     @NvBh1, @QlCn1, N'TU_CHOI',   N'Hóa đơn đã quá thời hạn hủy theo quy định',   DATEADD(DAY, -1, @HomNay), DATEADD(HOUR, 1, DATEADD(DAY, -1, @HomNay)));

INSERT INTO dbo.ChiTietDoiTra (MaYeuCau, MaHoaDon, MaSP, SoLuongTra)
SELECT yc.MaYeuCau, yc.MaHoaDon, MIN(ct.MaSP), 1.000
FROM dbo.YeuCauHuyDoiTra AS yc
JOIN dbo.ChiTietHoaDon AS ct ON ct.MaHoaDon = yc.MaHoaDon
WHERE yc.LoaiYeuCau = N'DOI_TRA'
GROUP BY yc.MaYeuCau, yc.MaHoaDon;

INSERT INTO dbo.NhatKyKiemToan (NguoiThucHien, TenBang, HanhDong, KhoaBanGhi, GiaTriCu, GiaTriMoi) VALUES
    (N'kho01.ql', N'dbo.PhieuNhap',       N'DUYET',   N'SoChungTu=PN001',   '{"TrangThai":"CHO_DUYET"}', '{"TrangThai":"HOAN_TAT"}'),
    (N'kho01.ql', N'dbo.PhieuNhap',       N'DUYET',   N'SoChungTu=PN_DEMO', '{"TrangThai":"CHO_DUYET"}', '{"TrangThai":"HOAN_TAT"}'),
    (N'kho03.ql', N'dbo.PhieuDieuChuyen', N'DUYET',   N'SoChungTu=DC002',   '{"TrangThai":"CHO_DUYET"}', '{"TrangThai":"DA_DUYET"}'),
    (N'kho02.ql', N'dbo.PhieuDieuChuyen', N'UPDATE',  N'SoChungTu=DC003',   '{"TrangThai":"DANG_VAN_CHUYEN"}', '{"TrangThai":"HOAN_TAT"}'),
    (N'cn01.ql',  N'dbo.YeuCauHuyDoiTra', N'TU_CHOI', N'MaHoaDon=' + CAST(@MaHD_Huy AS NVARCHAR(20)), '{"TrangThai":"CHO_DUYET"}', '{"TrangThai":"TU_CHOI"}');

DROP TABLE #Dem;
DROP TABLE #KH;
DROP TABLE #SP_BanChay;
DROP TABLE #SP_Cham;

COMMIT TRANSACTION;

END
ELSE
BEGIN
    PRINT N'Dữ liệu giao dịch đã tồn tại, bỏ qua.';
END;
GO

-- 10. Tạo sẵn 3 bản ghi lịch sử giá bán trong GiaBanLichSu để demo Temporal Table
IF NOT EXISTS (SELECT 1 FROM dbo.GiaBanLichSu)
BEGIN
    WAITFOR DELAY '00:00:01';
    UPDATE dbo.GiaBan
    SET GiaBan = GiaBan + 50000.00
    WHERE MaSP IN (N'SP001', N'SP002', N'SP003');
END;
GO
