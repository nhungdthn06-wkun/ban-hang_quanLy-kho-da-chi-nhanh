-- functions/R__10_fn_GiaTaiThoiDiem.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- BR02: giá bán của một sản phẩm tại một thời điểm, đọc từ bảng temporal GiaBan / GiaBanLichSu.
-- Lưu ý: SysStartTime/SysEndTime lưu theo giờ UTC, nên truyền thời điểm UTC (SYSUTCDATETIME()).
CREATE OR ALTER FUNCTION dbo.fn_GiaTaiThoiDiem(@MaSP NVARCHAR(30), @ThoiDiemUTC DATETIME2(0))
RETURNS TABLE
AS
RETURN
    SELECT MaSP, GiaBan, NguoiCapNhat, SysStartTime AS ApDungTuUTC, SysEndTime AS ApDungDenUTC
    FROM dbo.GiaBan FOR SYSTEM_TIME AS OF @ThoiDiemUTC
    WHERE MaSP = @MaSP;
GO
