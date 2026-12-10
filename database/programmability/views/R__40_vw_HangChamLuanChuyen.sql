-- views/R__40_vw_HangChamLuanChuyen.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC17: còn tồn nhưng không bán được trong NGAY_KHONG_LUAN_CHUYEN ngày gần nhất.
CREATE OR ALTER VIEW dbo.vw_HangChamLuanChuyen
AS
SELECT t.MaKho, t.MaSP, t.SoLuongTon, lb.LanBanCuoi
FROM dbo.TonKho t
CROSS JOIN (SELECT ISNULL(MAX(TRY_CAST(GiaTri AS INT)), 90) AS SoNgay
            FROM dbo.ThamSoHeThong WHERE TenThamSo = N'NGAY_KHONG_LUAN_CHUYEN') ts
OUTER APPLY (SELECT MAX(g.NgayGiaoDich) AS LanBanCuoi
             FROM dbo.GiaoDichTonKho g
             WHERE g.MaSP = t.MaSP AND g.MaKho = t.MaKho AND g.LoaiGiaoDich = N'BAN_HANG') lb
WHERE t.SoLuongTon > 0
  AND (lb.LanBanCuoi IS NULL OR lb.LanBanCuoi < DATEADD(DAY, -ts.SoNgay, SYSDATETIME()));
GO
