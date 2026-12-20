-- views/R__40_vw_PhieuChoDuyet.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Màn hình "Duyệt phiếu": CHỈ những chứng từ mà NGƯỜI ĐANG ĐĂNG NHẬP có quyền xử lý.
--   QL kho : PN / PX / KK đang CHO_DUYET ở kho mình quản lý (không phải phiếu do mình lập)
--            DC CHO_DUYET mà mình là QL kho XUẤT                       -> ViecCanLam = DUYET
--            DC DANG_VAN_CHUYEN mà mình là QL kho NHẬN                 -> ViecCanLam = XAC_NHAN_NHAN
--   QL chi nhánh : yêu cầu hủy / đổi trả CHO_DUYET của các kho thuộc chi nhánh mình (không do mình tạo)
-- Vai trò khác (kể cả Quản trị viên) không có việc duyệt nên view trả 0 dòng.
CREATE OR ALTER VIEW dbo.vw_PhieuChoDuyet
AS
SELECT N'PN' AS LoaiPhieu, N'DUYET' AS ViecCanLam, p.MaPhieuNhap AS MaPhieu, p.SoChungTu,
       p.MaKho, CAST(NULL AS NVARCHAR(10)) AS MaKhoNhan, k.MaChiNhanh,
       p.NguoiLap, nv.HoTen AS TenNguoiLap, p.NgayLap,
       (SELECT COUNT(*) FROM dbo.ChiTietPhieuNhap ct WHERE ct.MaPhieuNhap = p.MaPhieuNhap) AS SoDong,
       (SELECT SUM(ct.SoLuong) FROM dbo.ChiTietPhieuNhap ct WHERE ct.MaPhieuNhap = p.MaPhieuNhap) AS TongSoLuong
FROM dbo.PhieuNhap p
JOIN dbo.Kho k ON k.MaKho = p.MaKho
JOIN dbo.NhanVien nv ON nv.MaNV = p.NguoiLap
JOIN dbo.PhanCongKho pc ON pc.MaKho = p.MaKho AND pc.LoaiPhanCong = N'QUAN_LY'
JOIN dbo.fn_NguoiDungHienTai() u ON u.MaNV = pc.MaNV AND u.MaVaiTro = N'QL_KHO'
WHERE p.TrangThai = N'CHO_DUYET' AND p.NguoiLap <> u.MaNV
UNION ALL
SELECT N'PX', N'DUYET', p.MaPhieuXuat, p.SoChungTu, p.MaKho, NULL, k.MaChiNhanh, p.NguoiLap, nv.HoTen, p.NgayLap,
       (SELECT COUNT(*) FROM dbo.ChiTietPhieuXuat ct WHERE ct.MaPhieuXuat = p.MaPhieuXuat),
       (SELECT SUM(ct.SoLuong) FROM dbo.ChiTietPhieuXuat ct WHERE ct.MaPhieuXuat = p.MaPhieuXuat)
FROM dbo.PhieuXuat p
JOIN dbo.Kho k ON k.MaKho = p.MaKho
JOIN dbo.NhanVien nv ON nv.MaNV = p.NguoiLap
JOIN dbo.PhanCongKho pc ON pc.MaKho = p.MaKho AND pc.LoaiPhanCong = N'QUAN_LY'
JOIN dbo.fn_NguoiDungHienTai() u ON u.MaNV = pc.MaNV AND u.MaVaiTro = N'QL_KHO'
WHERE p.TrangThai = N'CHO_DUYET' AND p.NguoiLap <> u.MaNV
UNION ALL
SELECT N'DC', N'DUYET', p.MaPhieuDC, p.SoChungTu, p.MaKhoXuat, p.MaKhoNhan, k.MaChiNhanh, p.NguoiLap, nv.HoTen, p.NgayLap,
       (SELECT COUNT(*) FROM dbo.ChiTietDieuChuyen ct WHERE ct.MaPhieuDC = p.MaPhieuDC),
       (SELECT SUM(ct.SoLuongXuat) FROM dbo.ChiTietDieuChuyen ct WHERE ct.MaPhieuDC = p.MaPhieuDC)
FROM dbo.PhieuDieuChuyen p
JOIN dbo.Kho k ON k.MaKho = p.MaKhoXuat
JOIN dbo.NhanVien nv ON nv.MaNV = p.NguoiLap
JOIN dbo.PhanCongKho pc ON pc.MaKho = p.MaKhoXuat AND pc.LoaiPhanCong = N'QUAN_LY'
JOIN dbo.fn_NguoiDungHienTai() u ON u.MaNV = pc.MaNV AND u.MaVaiTro = N'QL_KHO'
WHERE p.TrangThai = N'CHO_DUYET' AND p.NguoiLap <> u.MaNV
UNION ALL
SELECT N'DC', N'XAC_NHAN_NHAN', p.MaPhieuDC, p.SoChungTu, p.MaKhoXuat, p.MaKhoNhan, k.MaChiNhanh, p.NguoiLap, nv.HoTen, p.NgayLap,
       (SELECT COUNT(*) FROM dbo.ChiTietDieuChuyen ct WHERE ct.MaPhieuDC = p.MaPhieuDC),
       (SELECT SUM(ct.SoLuongXuat) FROM dbo.ChiTietDieuChuyen ct WHERE ct.MaPhieuDC = p.MaPhieuDC)
FROM dbo.PhieuDieuChuyen p
JOIN dbo.Kho k ON k.MaKho = p.MaKhoNhan
JOIN dbo.NhanVien nv ON nv.MaNV = p.NguoiLap
JOIN dbo.PhanCongKho pc ON pc.MaKho = p.MaKhoNhan AND pc.LoaiPhanCong = N'QUAN_LY'
JOIN dbo.fn_NguoiDungHienTai() u ON u.MaNV = pc.MaNV AND u.MaVaiTro = N'QL_KHO'
WHERE p.TrangThai = N'DANG_VAN_CHUYEN'
UNION ALL
SELECT N'KK', N'DUYET', p.MaPhieuKK, p.SoChungTu, p.MaKho, NULL, k.MaChiNhanh, p.NguoiLap, nv.HoTen, p.NgayLap,
       (SELECT COUNT(*) FROM dbo.ChiTietKiemKe ct WHERE ct.MaPhieuKK = p.MaPhieuKK AND ct.ChenhLech <> 0),
       (SELECT SUM(ct.ChenhLech) FROM dbo.ChiTietKiemKe ct WHERE ct.MaPhieuKK = p.MaPhieuKK)
FROM dbo.PhieuKiemKe p
JOIN dbo.Kho k ON k.MaKho = p.MaKho
JOIN dbo.NhanVien nv ON nv.MaNV = p.NguoiLap
JOIN dbo.PhanCongKho pc ON pc.MaKho = p.MaKho AND pc.LoaiPhanCong = N'QUAN_LY'
JOIN dbo.fn_NguoiDungHienTai() u ON u.MaNV = pc.MaNV AND u.MaVaiTro = N'QL_KHO'
WHERE p.TrangThai = N'CHO_DUYET' AND p.NguoiLap <> u.MaNV
UNION ALL
SELECT CASE y.LoaiYeuCau WHEN N'HUY' THEN N'YC_HUY' ELSE N'YC_DOI_TRA' END, N'DUYET',
       y.MaYeuCau, h.SoHoaDon, h.MaKho, NULL, k.MaChiNhanh, y.NguoiYeuCau, nv.HoTen, y.NgayYeuCau,
       (SELECT COUNT(*) FROM dbo.ChiTietDoiTra ct WHERE ct.MaYeuCau = y.MaYeuCau),
       (SELECT SUM(ct.SoLuongTra) FROM dbo.ChiTietDoiTra ct WHERE ct.MaYeuCau = y.MaYeuCau)
FROM dbo.YeuCauHuyDoiTra y
JOIN dbo.HoaDon h ON h.MaHoaDon = y.MaHoaDon
JOIN dbo.Kho k ON k.MaKho = h.MaKho
JOIN dbo.NhanVien nv ON nv.MaNV = y.NguoiYeuCau
JOIN dbo.fn_NguoiDungHienTai() u ON u.MaVaiTro = N'QL_CHI_NHANH' AND u.MaChiNhanh = k.MaChiNhanh
WHERE y.TrangThai = N'CHO_DUYET' AND y.NguoiYeuCau <> u.MaNV;
GO
