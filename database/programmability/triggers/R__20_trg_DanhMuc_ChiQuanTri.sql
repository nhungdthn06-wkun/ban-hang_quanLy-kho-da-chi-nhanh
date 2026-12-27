-- triggers/R__20_trg_DanhMuc_ChiQuanTri.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- "Admin quản lý dữ liệu toàn hệ thống": khi ứng dụng (role r_UngDung) ghi các bảng danh mục dưới đây
-- thì người của phiên phải là QUAN_TRI. DBA / Flyway (không thuộc r_UngDung) vẫn nạp seed bình thường.
-- Một trigger cho mỗi bảng, cùng một điều kiện.
CREATE OR ALTER TRIGGER dbo.trg_ChiNhanh_ChiQuanTri ON dbo.ChiNhanh AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF (EXISTS (SELECT 1 FROM inserted) OR EXISTS (SELECT 1 FROM deleted))
       AND IS_ROLEMEMBER(N'r_UngDung') = 1 AND ISNULL(dbo.fn_VaiTroHienTai(), N'') <> N'QUAN_TRI'
        THROW 50130, N'Chỉ Quản trị viên được thay đổi danh mục chi nhánh.', 1;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_Kho_ChiQuanTri ON dbo.Kho AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF (EXISTS (SELECT 1 FROM inserted) OR EXISTS (SELECT 1 FROM deleted))
       AND IS_ROLEMEMBER(N'r_UngDung') = 1 AND ISNULL(dbo.fn_VaiTroHienTai(), N'') <> N'QUAN_TRI'
        THROW 50130, N'Chỉ Quản trị viên được thay đổi danh mục kho.', 1;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_DonViTinh_ChiQuanTri ON dbo.DonViTinh AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF (EXISTS (SELECT 1 FROM inserted) OR EXISTS (SELECT 1 FROM deleted))
       AND IS_ROLEMEMBER(N'r_UngDung') = 1 AND ISNULL(dbo.fn_VaiTroHienTai(), N'') <> N'QUAN_TRI'
        THROW 50130, N'Chỉ Quản trị viên được thay đổi đơn vị tính.', 1;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_DanhMucSanPham_ChiQuanTri ON dbo.DanhMucSanPham AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF (EXISTS (SELECT 1 FROM inserted) OR EXISTS (SELECT 1 FROM deleted))
       AND IS_ROLEMEMBER(N'r_UngDung') = 1 AND ISNULL(dbo.fn_VaiTroHienTai(), N'') <> N'QUAN_TRI'
        THROW 50130, N'Chỉ Quản trị viên được thay đổi danh mục sản phẩm.', 1;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_SanPham_ChiQuanTri ON dbo.SanPham AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF (EXISTS (SELECT 1 FROM inserted) OR EXISTS (SELECT 1 FROM deleted))
       AND IS_ROLEMEMBER(N'r_UngDung') = 1 AND ISNULL(dbo.fn_VaiTroHienTai(), N'') <> N'QUAN_TRI'
        THROW 50130, N'Chỉ Quản trị viên được thay đổi sản phẩm.', 1;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_NhaCungCap_ChiQuanTri ON dbo.NhaCungCap AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF (EXISTS (SELECT 1 FROM inserted) OR EXISTS (SELECT 1 FROM deleted))
       AND IS_ROLEMEMBER(N'r_UngDung') = 1 AND ISNULL(dbo.fn_VaiTroHienTai(), N'') <> N'QUAN_TRI'
        THROW 50130, N'Chỉ Quản trị viên được thay đổi nhà cung cấp.', 1;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_ThamSoHeThong_ChiQuanTri ON dbo.ThamSoHeThong AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF (EXISTS (SELECT 1 FROM inserted) OR EXISTS (SELECT 1 FROM deleted))
       AND IS_ROLEMEMBER(N'r_UngDung') = 1 AND ISNULL(dbo.fn_VaiTroHienTai(), N'') <> N'QUAN_TRI'
        THROW 50130, N'Chỉ Quản trị viên được thay đổi tham số hệ thống.', 1;
END;
GO
