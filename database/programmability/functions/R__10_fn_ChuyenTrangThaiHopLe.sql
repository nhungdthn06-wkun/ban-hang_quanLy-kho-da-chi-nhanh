-- functions/R__10_fn_ChuyenTrangThaiHopLe.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR07: danh sách chuyển trạng thái hợp lệ. Chỉ dùng đúng các giá trị khai báo trong CHECK của V1:
--   PhieuNhap/PhieuXuat : NHAP, CHO_DUYET, HOAN_TAT, TU_CHOI, HUY
--   PhieuDieuChuyen     : NHAP, CHO_DUYET, DA_DUYET, DANG_VAN_CHUYEN, HOAN_TAT, TU_CHOI, HUY
--   PhieuKiemKe         : DANG_KIEM_KE, CHO_DUYET, HOAN_TAT, TU_CHOI
--   HoaDon              : NHAP, HOAN_TAT, CHO_DUYET_DOI_TRA, DA_HUY, DA_DOI_TRA
--   YeuCauHuyDoiTra     : CHO_DUYET, DA_DUYET, TU_CHOI
-- @Loai: PHIEU (phiếu nhập, phiếu xuất) | DC (điều chuyển) | KK (kiểm kê) | HD (hóa đơn) | YC (yêu cầu hủy/đổi trả)
CREATE OR ALTER FUNCTION dbo.fn_ChuyenTrangThaiHopLe(@Loai NVARCHAR(10), @Cu NVARCHAR(30), @Moi NVARCHAR(30))
RETURNS BIT
AS
BEGIN
    IF @Cu = @Moi RETURN 1;
    DECLARE @k NVARCHAR(80) = CONCAT(@Loai, N':', @Cu, N'>', @Moi);
    RETURN CASE WHEN @k IN (
        -- Phiếu nhập / phiếu xuất
        N'PHIEU:NHAP>CHO_DUYET', N'PHIEU:NHAP>HUY',
        N'PHIEU:CHO_DUYET>HOAN_TAT', N'PHIEU:CHO_DUYET>TU_CHOI', N'PHIEU:CHO_DUYET>HUY',
        -- Phiếu điều chuyển (BR06: duyệt ở kho xuất -> xuất hàng -> kho nhận xác nhận)
        N'DC:NHAP>CHO_DUYET', N'DC:NHAP>HUY',
        N'DC:CHO_DUYET>DA_DUYET', N'DC:CHO_DUYET>TU_CHOI', N'DC:CHO_DUYET>HUY',
        N'DC:DA_DUYET>DANG_VAN_CHUYEN', N'DC:DA_DUYET>HUY',
        N'DC:DANG_VAN_CHUYEN>HOAN_TAT',
        -- Phiếu kiểm kê
        N'KK:DANG_KIEM_KE>CHO_DUYET', N'KK:CHO_DUYET>HOAN_TAT', N'KK:CHO_DUYET>TU_CHOI',
        -- Hóa đơn: yêu cầu bị từ chối thì quay về trạng thái trước khi yêu cầu
        N'HD:NHAP>HOAN_TAT',
        N'HD:HOAN_TAT>CHO_DUYET_DOI_TRA', N'HD:DA_DOI_TRA>CHO_DUYET_DOI_TRA',
        N'HD:CHO_DUYET_DOI_TRA>DA_HUY', N'HD:CHO_DUYET_DOI_TRA>DA_DOI_TRA',
        N'HD:CHO_DUYET_DOI_TRA>HOAN_TAT',
        -- Yêu cầu hủy / đổi trả
        N'YC:CHO_DUYET>DA_DUYET', N'YC:CHO_DUYET>TU_CHOI')
    THEN 1 ELSE 0 END;
END;
GO
