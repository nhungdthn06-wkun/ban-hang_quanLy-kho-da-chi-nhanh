-- views/R__40_vw_TonKhoChiTiet.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC14: số lượng tồn hiện tại kèm tên kho, chi nhánh, sản phẩm, danh mục, đơn vị tính.
-- BR09: chỉ gồm các kho người đang đăng nhập được xem (fn_KhoPhamViHienTai). Chưa gắn phiên thì 0 dòng.
-- Không tính giá trị tồn bằng tiền (nhóm thống nhất không dùng giá vốn).
CREATE OR ALTER VIEW dbo.vw_TonKhoChiTiet
AS
SELECT t.MaKho, k.TenKho, k.MaChiNhanh, cn.TenChiNhanh,
       t.MaSP, sp.TenSP, sp.MaDanhMuc, dm.TenDanhMuc, dvt.TenDVT,
       t.SoLuongTon, t.NgayCapNhat
FROM dbo.TonKho t
JOIN dbo.Kho k              ON k.MaKho = t.MaKho
JOIN dbo.ChiNhanh cn        ON cn.MaChiNhanh = k.MaChiNhanh
JOIN dbo.SanPham sp         ON sp.MaSP = t.MaSP
JOIN dbo.DanhMucSanPham dm  ON dm.MaDanhMuc = sp.MaDanhMuc
JOIN dbo.DonViTinh dvt      ON dvt.MaDVT = sp.MaDVT
WHERE t.MaKho IN (SELECT MaKho FROM dbo.fn_KhoPhamViHienTai());
GO
