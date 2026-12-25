-- views/R__41_vw_CanhBaoSapHet.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- UC17: sản phẩm có tồn nhỏ hơn hoặc bằng ngưỡng NGUONG_CANH_BAO_TON (phạm vi kho theo vw_TonKhoChiTiet).
CREATE OR ALTER VIEW dbo.vw_CanhBaoSapHet
AS
SELECT v.*, ts.Nguong
FROM dbo.vw_TonKhoChiTiet v
CROSS JOIN (SELECT ISNULL(MAX(TRY_CAST(GiaTri AS DECIMAL(18,3))), 10) AS Nguong
            FROM dbo.ThamSoHeThong WHERE TenThamSo = N'NGUONG_CANH_BAO_TON') ts
WHERE v.SoLuongTon <= ts.Nguong;
GO
