-- views/R__41_vw_TonKho_PhamVi.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR09: tồn kho chỉ gồm các kho người đang đăng nhập được xem (dựa vào SESSION_CONTEXT 'MaNV').
-- Chưa đặt phiên làm việc (usp_PhienLamViec_Dat) thì view trả về 0 dòng.
CREATE OR ALTER VIEW dbo.vw_TonKho_PhamVi
AS
SELECT v.*
FROM dbo.vw_TonKhoChiTiet v
WHERE v.MaKho IN (SELECT MaKho FROM dbo.fn_KhoDuocXem(dbo.fn_MaNVHienTai()));
GO
