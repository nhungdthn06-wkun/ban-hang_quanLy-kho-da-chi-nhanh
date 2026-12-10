-- views/R__40_vw_TonKhoChiTiet.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC14: tồn kho kèm tên kho, chi nhánh, sản phẩm, danh mục, đơn vị tính và giá bán hiện hành.
CREATE OR ALTER VIEW dbo.vw_TonKhoChiTiet
AS
SELECT t.MaKho, k.TenKho, k.MaChiNhanh, cn.TenChiNhanh,
       t.MaSP, sp.TenSP, sp.MaDanhMuc, dm.TenDanhMuc, dvt.TenDVT,
       t.SoLuongTon, gb.GiaBan AS GiaBanHienHanh, t.NgayCapNhat
FROM dbo.TonKho t
JOIN dbo.Kho k              ON k.MaKho = t.MaKho
JOIN dbo.ChiNhanh cn        ON cn.MaChiNhanh = k.MaChiNhanh
JOIN dbo.SanPham sp         ON sp.MaSP = t.MaSP
JOIN dbo.DanhMucSanPham dm  ON dm.MaDanhMuc = sp.MaDanhMuc
JOIN dbo.DonViTinh dvt      ON dvt.MaDVT = sp.MaDVT
LEFT JOIN dbo.GiaBan gb     ON gb.MaSP = t.MaSP;
GO
