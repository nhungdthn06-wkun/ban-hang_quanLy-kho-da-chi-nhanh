-- triggers/R__20_trg_KhachHang_QuyenGhi.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Khách hàng được thêm / sửa bởi Quản trị viên, QL chi nhánh và NV bán hàng (khi lập hóa đơn).
CREATE OR ALTER TRIGGER dbo.trg_KhachHang_QuyenGhi
ON dbo.KhachHang
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF (EXISTS (SELECT 1 FROM inserted) OR EXISTS (SELECT 1 FROM deleted))
       AND IS_ROLEMEMBER(N'r_UngDung') = 1
       AND ISNULL(dbo.fn_VaiTroHienTai(), N'') NOT IN (N'QUAN_TRI', N'QL_CHI_NHANH', N'NV_BAN_HANG')
        THROW 50131, N'Chỉ Quản trị viên, QL chi nhánh hoặc NV bán hàng được thêm / sửa khách hàng.', 1;
END;
GO
