-- ============================================================================
-- V3__seed_danh_muc.sql  |  Dữ liệu danh mục nền (chạy lại được nhiều lần)
-- Tài khoản mẫu dùng hash bcrypt thật ($2a$10$...) của mật khẩu dev: Admin@123
-- ============================================================================
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.ChiNhanh WHERE MaChiNhanh = N'CN01')
BEGIN

BEGIN TRANSACTION;

-- 1. Chi nhánh và Kho hàng (mỗi chi nhánh 2 kho)
INSERT INTO dbo.ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi) VALUES
    (N'CN01', N'Chi nhánh Hà Nội',  N'120 Cầu Giấy, Hà Nội'),
    (N'CN02', N'Chi nhánh Đà Nẵng', N'45 Nguyễn Văn Linh, Đà Nẵng'),
    (N'CN03', N'Chi nhánh TP.HCM',  N'280 Cách Mạng Tháng 8, TP. Hồ Chí Minh');

INSERT INTO dbo.Kho (MaKho, TenKho, MaChiNhanh) VALUES
    (N'KHO01', N'Kho Hà Nội 1',  N'CN01'),
    (N'KHO02', N'Kho Hà Nội 2',  N'CN01'),
    (N'KHO03', N'Kho Đà Nẵng 1', N'CN02'),
    (N'KHO04', N'Kho Đà Nẵng 2', N'CN02'),
    (N'KHO05', N'Kho TP.HCM 1',  N'CN03'),
    (N'KHO06', N'Kho TP.HCM 2',  N'CN03');

-- 2. Vai trò, Nhân viên, Tài khoản và Phân công kho
INSERT INTO dbo.VaiTro (MaVaiTro, TenVaiTro) VALUES
    (N'QUAN_TRI',     N'Quản trị viên'),
    (N'QL_CHI_NHANH', N'Quản lý chi nhánh'),
    (N'QL_KHO',       N'Quản lý kho'),
    (N'NV_KHO',       N'Nhân viên kho'),
    (N'NV_BAN_HANG',  N'Nhân viên bán hàng');

INSERT INTO dbo.NhanVien (HoTen, GioiTinh, MaVaiTro, MaChiNhanh) VALUES
    (N'Nguyễn Minh Quân',  N'NAM', N'QUAN_TRI',     NULL),
    (N'Trần Thị Lan Anh',  N'NU',  N'QL_CHI_NHANH', N'CN01'),
    (N'Lê Hoàng Nam',      N'NAM', N'QL_KHO',       N'CN01'),
    (N'Phạm Đức Thắng',    N'NAM', N'NV_KHO',       N'CN01'),
    (N'Vũ Thu Hương',      N'NU',  N'NV_BAN_HANG',  N'CN01'),
    (N'Đặng Quốc Bảo',     N'NAM', N'QL_CHI_NHANH', N'CN02'),
    (N'Ngô Thị Thanh Tâm', N'NU',  N'QL_KHO',       N'CN02'),
    (N'Hoàng Anh Tuấn',    N'NAM', N'NV_KHO',       N'CN02'),
    (N'Bùi Thị Ngọc Hân',  N'NU',  N'NV_BAN_HANG',  N'CN02'),
    (N'Nguyễn Thị Thu Hà', N'NU',  N'QL_CHI_NHANH', N'CN03'),
    (N'Trịnh Văn Khoa',    N'NAM', N'QL_KHO',       N'CN03'),
    (N'Phan Hữu Tín',      N'NAM', N'NV_KHO',       N'CN03'),
    (N'Đỗ Thị Mỹ Duyên',   N'NU',  N'NV_BAN_HANG',  N'CN03');

-- Hash bcrypt thật của mật khẩu 'Admin@123' (60 ký tự, tương thích Spring Security)
INSERT INTO dbo.TaiKhoan (MaNV, TenDangNhap, MatKhauBam)
SELECT nv.MaNV,
       v.TenDangNhap,
       N'$2a$10$7EqJtq98hPqEX7fNZaFWoOcq0BrSgLcdMGnl8Palm5eMXF34wdbjS'
FROM (VALUES
    (N'Nguyễn Minh Quân',  N'admin'),
    (N'Trần Thị Lan Anh',  N'cn01.ql'),
    (N'Lê Hoàng Nam',      N'kho01.ql'),
    (N'Phạm Đức Thắng',    N'kho01.nv'),
    (N'Vũ Thu Hương',      N'bh01.nv'),
    (N'Đặng Quốc Bảo',     N'cn02.ql'),
    (N'Ngô Thị Thanh Tâm', N'kho02.ql'),
    (N'Hoàng Anh Tuấn',    N'kho02.nv'),
    (N'Bùi Thị Ngọc Hân',  N'bh02.nv'),
    (N'Nguyễn Thị Thu Hà', N'cn03.ql'),
    (N'Trịnh Văn Khoa',    N'kho03.ql'),
    (N'Phan Hữu Tín',      N'kho03.nv'),
    (N'Đỗ Thị Mỹ Duyên',   N'bh03.nv')
) AS v(HoTen, TenDangNhap)
JOIN dbo.NhanVien AS nv ON nv.HoTen = v.HoTen;

-- Mỗi kho có đúng 1 QUAN_LY (thỏa UQ_PhanCongKho_QuanLy_MoiKho)
INSERT INTO dbo.PhanCongKho (MaNV, MaKho, LoaiPhanCong)
SELECT tk.MaNV, v.MaKho, v.LoaiPhanCong
FROM (VALUES
    (N'kho01.ql', N'KHO01', N'QUAN_LY'),   (N'kho01.ql', N'KHO02', N'QUAN_LY'),
    (N'kho01.nv', N'KHO01', N'NHAN_VIEN'), (N'kho01.nv', N'KHO02', N'NHAN_VIEN'),
    (N'bh01.nv',  N'KHO01', N'NHAN_VIEN'), (N'bh01.nv',  N'KHO02', N'NHAN_VIEN'),
    (N'kho02.ql', N'KHO03', N'QUAN_LY'),   (N'kho02.ql', N'KHO04', N'QUAN_LY'),
    (N'kho02.nv', N'KHO03', N'NHAN_VIEN'), (N'kho02.nv', N'KHO04', N'NHAN_VIEN'),
    (N'bh02.nv',  N'KHO03', N'NHAN_VIEN'), (N'bh02.nv',  N'KHO04', N'NHAN_VIEN'),
    (N'kho03.ql', N'KHO05', N'QUAN_LY'),   (N'kho03.ql', N'KHO06', N'QUAN_LY'),
    (N'kho03.nv', N'KHO05', N'NHAN_VIEN'), (N'kho03.nv', N'KHO06', N'NHAN_VIEN'),
    (N'bh03.nv',  N'KHO05', N'NHAN_VIEN'), (N'bh03.nv',  N'KHO06', N'NHAN_VIEN')
) AS v(TenDangNhap, MaKho, LoaiPhanCong)
JOIN dbo.TaiKhoan AS tk ON tk.TenDangNhap = v.TenDangNhap;

-- 3. Đơn vị tính, Danh mục sản phẩm và Nhà cung cấp
INSERT INTO dbo.DonViTinh (MaDVT, TenDVT) VALUES
    (N'CAI',   N'Cái'),
    (N'HOP',   N'Hộp'),
    (N'KG',    N'Kilogram'),
    (N'LIT',   N'Lít'),
    (N'THUNG', N'Thùng');

INSERT INTO dbo.DanhMucSanPham (TenDanhMuc, MaDanhMucCha) VALUES
    (N'Điện tử',  NULL),
    (N'Gia dụng', NULL);

INSERT INTO dbo.DanhMucSanPham (TenDanhMuc, MaDanhMucCha)
SELECT v.TenDanhMuc, p.MaDanhMuc
FROM (VALUES
    (N'Điện thoại', N'Điện tử'),
    (N'Laptop',     N'Điện tử'),
    (N'Đồ bếp',     N'Gia dụng'),
    (N'Đồ vệ sinh', N'Gia dụng')
) AS v(TenDanhMuc, TenCha)
JOIN dbo.DanhMucSanPham AS p ON p.TenDanhMuc = v.TenCha;

INSERT INTO dbo.NhaCungCap (MaNCC, TenNCC, SoDienThoai, DiaChi) VALUES
    (N'NCC01', N'Công ty Phân phối Công Nghệ Việt', N'02438880001', N'Cầu Giấy, Hà Nội'),
    (N'NCC02', N'Công ty Thương mại Miền Trung',    N'02363880002', N'Hải Châu, Đà Nẵng'),
    (N'NCC03', N'Công ty TNHH Điện tử Phương Nam',  N'02838880003', N'Quận 3, TP. Hồ Chí Minh');

-- 4. Đối tác mua sỉ B2B mặc định & Tham số hệ thống
INSERT INTO dbo.KhachHang (LoaiDonVi, TenDoiTac, NguoiLienHe, SoDienThoai, Email, DiaChi) VALUES
    (N'CHUOI_BAN_LE', N'Chuỗi CellphoneS Cầu Giấy',       N'Nguyễn Minh Anh', N'02471090001', N'muahang@cellphones.vn',   N'125 Cầu Giấy, Hà Nội'),
    (N'SIEU_THI',     N'Hệ thống Siêu thị WinMart HN',    N'Trần Bảo Ngọc',   N'02471090002', N'b2b@winmart.vn',          N'222 Trần Duy Hưng, Hà Nội'),
    (N'TTTM',         N'TTTM AEON Mall Long Biên',        N'Lê Quốc Huy',     N'02471090003', N'supply@aeonmall.vn',      N'27 Cổ Linh, Long Biên, Hà Nội'),
    (N'DAI_LY',       N'Đại lý Điện máy Hoàng Long',      N'Phạm Gia Hân',    N'02363890004', N'hoanglong@daily.vn',      N'88 Nguyễn Văn Linh, Đà Nẵng'),
    (N'KHO_NHO',      N'Kho sỉ vệ tinh Gia dụng Việt',    N'Đoàn Minh Khoa',  N'02838990005', N'khosi@giadungviet.vn',    N'14 Cộng Hòa, Tân Bình, TP.HCM'),
    (N'DOANH_NGHIEP', N'Công ty Thương mại Phương Đông',  N'Vũ Hoàng Nam',    N'02438990006', N'procurement@phuongdong.vn', N'18 Láng Hạ, Hà Nội');

INSERT INTO dbo.ThamSoHeThong (TenThamSo, GiaTri, MoTa) VALUES
    (N'SO_NGAY_DOI_TRA',        N'7',   N'Số ngày tối đa được hủy hoặc đổi trả hóa đơn'),
    (N'NGUONG_CANH_BAO_TON',    N'10',  N'Ngưỡng số lượng cảnh báo hàng sắp hết'),
    (N'NGAY_KHONG_LUAN_CHUYEN', N'90',  N'Số ngày không bán được thì coi là hàng chậm luân chuyển'),
    (N'TIEN_TO_PHIEU_NHAP',     N'PN',  N'Tiền tố số chứng từ phiếu nhập'),
    (N'TIEN_TO_PHIEU_XUAT',     N'PX',  N'Tiền tố số chứng từ phiếu xuất'),
    (N'TIEN_TO_PHIEU_DC',       N'DC',  N'Tiền tố số chứng từ phiếu điều chuyển'),
    (N'TIEN_TO_PHIEU_KK',       N'KK',  N'Tiền tố số chứng từ phiếu kiểm kê'),
    (N'TIEN_TO_HOA_DON',        N'HD',  N'Tiền tố số hóa đơn'),
    (N'SL_TOI_THIEU_DON_SI',    N'10',  N'Tổng số lượng tối thiểu của một đơn xuất bán sỉ'),
    (N'BAC_CK_1_SL',            N'20',  N'Bậc 1: Số lượng dòng tối thiểu để hưởng chiết khấu sỉ bậc 1'),
    (N'BAC_CK_1_PT',            N'5',   N'Bậc 1: Phần trăm chiết khấu (%) khi đạt số lượng bậc 1'),
    (N'BAC_CK_2_SL',            N'50',  N'Bậc 2: Số lượng dòng tối thiểu để hưởng chiết khấu sỉ bậc 2'),
    (N'BAC_CK_2_PT',            N'10',  N'Bậc 2: Phần trăm chiết khấu (%) khi đạt số lượng bậc 2'),
    (N'BAC_CK_3_SL',            N'100', N'Bậc 3: Số lượng dòng tối thiểu để hưởng chiết khấu sỉ bậc 3'),
    (N'BAC_CK_3_PT',            N'15',  N'Bậc 3: Phần trăm chiết khấu (%) khi đạt số lượng bậc 3');

COMMIT TRANSACTION;

END
ELSE
BEGIN
    PRINT N'Dữ liệu danh mục đã tồn tại, bỏ qua.';
END;
GO
