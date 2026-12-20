-- views/R__40_vw_NhapXuatTon_Thang.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC17: báo cáo nhập - xuất - tồn theo tháng, kho, sản phẩm (chỉ số lượng).
--   TonDauKy + NhapMua + NhanDieuChuyen + HangTraLai - BanHang - XuatKhac - XuatDieuChuyen + DieuChinhKiemKe = TonCuoiKy
-- Tính từ sổ GiaoDichTonKho nên khớp TonKho (xem vw_KiemTraNhatQuanTon). Lọc theo phạm vi kho (BR09).
CREATE OR ALTER VIEW dbo.vw_NhapXuatTon_Thang
AS
WITH Thang AS (
    SELECT DATEFROMPARTS(YEAR(g.NgayGiaoDich), MONTH(g.NgayGiaoDich), 1) AS Thang, g.MaKho, g.MaSP,
           SUM(CASE WHEN g.LoaiGiaoDich = N'NHAP'            THEN  g.SoLuongThayDoi ELSE 0 END) AS NhapMua,
           SUM(CASE WHEN g.LoaiGiaoDich = N'DIEU_CHUYEN_VAO' THEN  g.SoLuongThayDoi ELSE 0 END) AS NhanDieuChuyen,
           SUM(CASE WHEN g.LoaiGiaoDich = N'HOAN_DOI_TRA'    THEN  g.SoLuongThayDoi ELSE 0 END) AS HangTraLai,
           SUM(CASE WHEN g.LoaiGiaoDich = N'BAN_HANG'        THEN -g.SoLuongThayDoi ELSE 0 END) AS BanHang,
           SUM(CASE WHEN g.LoaiGiaoDich = N'XUAT_KHAC'       THEN -g.SoLuongThayDoi ELSE 0 END) AS XuatKhac,
           SUM(CASE WHEN g.LoaiGiaoDich = N'DIEU_CHUYEN_RA'  THEN -g.SoLuongThayDoi ELSE 0 END) AS XuatDieuChuyen,
           SUM(CASE WHEN g.LoaiGiaoDich = N'KIEM_KE'         THEN  g.SoLuongThayDoi ELSE 0 END) AS DieuChinhKiemKe,
           SUM(g.SoLuongThayDoi) AS ThayDoiRong
    FROM dbo.GiaoDichTonKho g
    WHERE g.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai())
    GROUP BY DATEFROMPARTS(YEAR(g.NgayGiaoDich), MONTH(g.NgayGiaoDich), 1), g.MaKho, g.MaSP)
SELECT Thang, MaKho, MaSP,
       SUM(ThayDoiRong) OVER (PARTITION BY MaKho, MaSP ORDER BY Thang ROWS UNBOUNDED PRECEDING) - ThayDoiRong AS TonDauKy,
       NhapMua, NhanDieuChuyen, HangTraLai, BanHang, XuatKhac, XuatDieuChuyen, DieuChinhKiemKe,
       SUM(ThayDoiRong) OVER (PARTITION BY MaKho, MaSP ORDER BY Thang ROWS UNBOUNDED PRECEDING) AS TonCuoiKy
FROM Thang;
GO
