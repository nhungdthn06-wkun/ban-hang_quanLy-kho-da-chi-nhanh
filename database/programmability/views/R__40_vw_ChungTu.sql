-- views/R__40_vw_ChungTu.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Danh sách chứng từ kho (PN, PX, DC, KK) trong phạm vi người đang đăng nhập.
-- Phiếu điều chuyển hiện cho cả kho xuất và kho nhận.
CREATE OR ALTER VIEW dbo.vw_ChungTu
AS
SELECT N'PN' AS LoaiPhieu, p.MaPhieuNhap AS MaPhieu, p.SoChungTu, p.MaKho, CAST(NULL AS NVARCHAR(10)) AS MaKhoNhan,
       CAST(NULL AS NVARCHAR(20)) AS LoaiXuat, p.MaNCC, p.NguoiLap, p.NguoiDuyet, CAST(NULL AS INT) AS NguoiXacNhan,
       p.TrangThai, p.NgayLap, p.NgayDuyet, CAST(NULL AS DATETIME2(0)) AS NgayXuat, CAST(NULL AS DATETIME2(0)) AS NgayNhan
FROM dbo.PhieuNhap p
WHERE p.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai())
UNION ALL
SELECT N'PX', p.MaPhieuXuat, p.SoChungTu, p.MaKho, NULL, p.LoaiXuat, p.MaNCC, p.NguoiLap, p.NguoiDuyet, NULL,
       p.TrangThai, p.NgayLap, p.NgayDuyet, NULL, NULL
FROM dbo.PhieuXuat p
WHERE p.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai())
UNION ALL
SELECT N'DC', p.MaPhieuDC, p.SoChungTu, p.MaKhoXuat, p.MaKhoNhan, NULL, NULL, p.NguoiLap, p.NguoiDuyet, p.NguoiXacNhan,
       p.TrangThai, p.NgayLap, p.NgayDuyet, p.NgayXuat, p.NgayNhan
FROM dbo.PhieuDieuChuyen p
WHERE p.MaKhoXuat IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai())
   OR p.MaKhoNhan IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai())
UNION ALL
SELECT N'KK', p.MaPhieuKK, p.SoChungTu, p.MaKho, NULL, NULL, NULL, p.NguoiLap, p.NguoiDuyet, NULL,
       p.TrangThai, p.NgayLap, p.NgayDuyet, NULL, NULL
FROM dbo.PhieuKiemKe p
WHERE p.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai());
GO
