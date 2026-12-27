-- views/R__40_vw_ChungTu_ChiTiet.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Dòng sản phẩm của chứng từ kho trong phạm vi người đang đăng nhập.
--   PN: SoLuong, DonGiaNhap | PX: SoLuong | DC: SoLuong (= xuất), SoLuongNhan, ChenhLech, LyDo
--   KK: SoLuong (= tồn sổ), SoLuongThucTe, ChenhLech
CREATE OR ALTER VIEW dbo.vw_ChungTu_ChiTiet
AS
SELECT N'PN' AS LoaiPhieu, ct.MaPhieuNhap AS MaPhieu, ct.MaSP, sp.TenSP, ct.SoLuong, ct.DonGiaNhap,
       CAST(NULL AS DECIMAL(18,3)) AS SoLuongNhan, CAST(NULL AS DECIMAL(18,3)) AS SoLuongThucTe,
       CAST(NULL AS DECIMAL(18,3)) AS ChenhLech, CAST(NULL AS NVARCHAR(255)) AS LyDo
FROM dbo.ChiTietPhieuNhap ct
JOIN dbo.PhieuNhap p ON p.MaPhieuNhap = ct.MaPhieuNhap
JOIN dbo.SanPham sp ON sp.MaSP = ct.MaSP
WHERE p.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai())
UNION ALL
SELECT N'PX', ct.MaPhieuXuat, ct.MaSP, sp.TenSP, ct.SoLuong, NULL, NULL, NULL, NULL, NULL
FROM dbo.ChiTietPhieuXuat ct
JOIN dbo.PhieuXuat p ON p.MaPhieuXuat = ct.MaPhieuXuat
JOIN dbo.SanPham sp ON sp.MaSP = ct.MaSP
WHERE p.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai())
UNION ALL
SELECT N'DC', ct.MaPhieuDC, ct.MaSP, sp.TenSP, ct.SoLuongXuat, NULL, ct.SoLuongNhan, NULL, ct.ChenhLech, ct.LyDoChenhLech
FROM dbo.ChiTietDieuChuyen ct
JOIN dbo.PhieuDieuChuyen p ON p.MaPhieuDC = ct.MaPhieuDC
JOIN dbo.SanPham sp ON sp.MaSP = ct.MaSP
WHERE p.MaKhoXuat IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai())
   OR p.MaKhoNhan IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai())
UNION ALL
SELECT N'KK', ct.MaPhieuKK, ct.MaSP, sp.TenSP, ct.SoLuongSo, NULL, NULL, ct.SoLuongThucTe, ct.ChenhLech, NULL
FROM dbo.ChiTietKiemKe ct
JOIN dbo.PhieuKiemKe p ON p.MaPhieuKK = ct.MaPhieuKK
JOIN dbo.SanPham sp ON sp.MaSP = ct.MaSP
WHERE p.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai());
GO
