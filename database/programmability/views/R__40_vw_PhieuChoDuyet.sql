-- views/R__40_vw_PhieuChoDuyet.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC10, UC13, UC09, UC16: mọi chứng từ đang chờ duyệt trên một danh sách (màn hình "Duyệt phiếu").
-- MaKho là kho chịu trách nhiệm duyệt (kho nhập/xuất, kho nguồn điều chuyển, kho đã bán).
CREATE OR ALTER VIEW dbo.vw_PhieuChoDuyet
AS
SELECT N'PN' AS LoaiPhieu, p.MaPhieuNhap AS MaPhieu, p.SoChungTu, p.MaKho, k.MaChiNhanh,
       p.NguoiLap, nv.HoTen AS TenNguoiLap, p.NgayLap,
       (SELECT SUM(ct.SoLuong * ct.DonGiaNhap) FROM dbo.ChiTietPhieuNhap ct WHERE ct.MaPhieuNhap = p.MaPhieuNhap) AS GiaTri
FROM dbo.PhieuNhap p JOIN dbo.Kho k ON k.MaKho = p.MaKho JOIN dbo.NhanVien nv ON nv.MaNV = p.NguoiLap
WHERE p.TrangThai = N'CHO_DUYET'
UNION ALL
SELECT N'PX', p.MaPhieuXuat, p.SoChungTu, p.MaKho, k.MaChiNhanh, p.NguoiLap, nv.HoTen, p.NgayLap, NULL
FROM dbo.PhieuXuat p JOIN dbo.Kho k ON k.MaKho = p.MaKho JOIN dbo.NhanVien nv ON nv.MaNV = p.NguoiLap
WHERE p.TrangThai = N'CHO_DUYET'
UNION ALL
SELECT N'DC', p.MaPhieuDC, p.SoChungTu, p.MaKhoXuat, k.MaChiNhanh, p.NguoiLap, nv.HoTen, p.NgayLap, NULL
FROM dbo.PhieuDieuChuyen p JOIN dbo.Kho k ON k.MaKho = p.MaKhoXuat JOIN dbo.NhanVien nv ON nv.MaNV = p.NguoiLap
WHERE p.TrangThai = N'CHO_DUYET'
UNION ALL
SELECT N'KK', p.MaPhieuKK, p.SoChungTu, p.MaKho, k.MaChiNhanh, p.NguoiLap, nv.HoTen, p.NgayLap, NULL
FROM dbo.PhieuKiemKe p JOIN dbo.Kho k ON k.MaKho = p.MaKho JOIN dbo.NhanVien nv ON nv.MaNV = p.NguoiLap
WHERE p.TrangThai = N'CHO_DUYET'
UNION ALL
SELECT CASE y.LoaiYeuCau WHEN N'HUY' THEN N'YC_HUY' ELSE N'YC_DOI_TRA' END,
       y.MaYeuCau, h.SoHoaDon, h.MaKho, k.MaChiNhanh, y.NguoiYeuCau, nv.HoTen, y.NgayYeuCau,
       (SELECT SUM(ct.SoLuongTra * cthd.DonGiaBan)
        FROM dbo.ChiTietDoiTra ct
        JOIN dbo.ChiTietHoaDon cthd ON cthd.MaHoaDon = ct.MaHoaDon AND cthd.MaSP = ct.MaSP
        WHERE ct.MaYeuCau = y.MaYeuCau)
FROM dbo.YeuCauHuyDoiTra y JOIN dbo.HoaDon h ON h.MaHoaDon = y.MaHoaDon
JOIN dbo.Kho k ON k.MaKho = h.MaKho JOIN dbo.NhanVien nv ON nv.MaNV = y.NguoiYeuCau
WHERE y.TrangThai = N'CHO_DUYET';
GO
