-- triggers/R__20_trg_ChiTietDieuChuyen_Khoa.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR06, BR07: khi phiếu còn NHAP được sửa số lượng xuất;
-- khi phiếu DANG_VAN_CHUYEN chỉ được ghi số lượng nhận và lý do chênh lệch; trạng thái khác thì khóa.
CREATE OR ALTER TRIGGER dbo.trg_ChiTietDieuChuyen_Khoa
ON dbo.ChiTietDieuChuyen
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM (SELECT MaPhieuDC FROM inserted UNION SELECT MaPhieuDC FROM deleted) x
               JOIN dbo.PhieuDieuChuyen p ON p.MaPhieuDC = x.MaPhieuDC
               WHERE p.TrangThai NOT IN (N'NHAP', N'DANG_VAN_CHUYEN'))
        THROW 50106, N'BR07: Phiếu điều chuyển đã gửi duyệt hoặc đã hoàn tất, không sửa được chi tiết.', 1;

    IF EXISTS (SELECT 1
               FROM (SELECT MaPhieuDC FROM inserted UNION SELECT MaPhieuDC FROM deleted) x
               JOIN dbo.PhieuDieuChuyen p ON p.MaPhieuDC = x.MaPhieuDC
               WHERE p.TrangThai = N'DANG_VAN_CHUYEN')
       AND (NOT EXISTS (SELECT 1 FROM inserted) OR NOT EXISTS (SELECT 1 FROM deleted) OR UPDATE(SoLuongXuat) OR UPDATE(MaSP))
        THROW 50107, N'BR06: Hàng đang vận chuyển chỉ được ghi số lượng nhận và lý do chênh lệch.', 1;
END;
GO
