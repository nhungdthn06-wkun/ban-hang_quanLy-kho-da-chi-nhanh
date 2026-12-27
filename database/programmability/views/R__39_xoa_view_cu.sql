-- views/R__39_xoa_view_cu.sql | DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Dọn view của phiên bản trước. Flyway không tự xóa đối tượng khi xóa file repeatable,
-- nên các view bỏ khỏi phạm vi V1 được DROP tại đây (chạy lại nhiều lần vẫn an toàn).
--   vw_GiaTriTon     : nhóm thống nhất KHÔNG dùng giá vốn / giá trị tồn bằng tiền (mục C của review).
--   vw_TonKho_PhamVi : đã gộp vào vw_TonKhoChiTiet (mọi view đều lọc theo phạm vi kho).
DROP VIEW IF EXISTS dbo.vw_GiaTriTon;
DROP VIEW IF EXISTS dbo.vw_TonKho_PhamVi;
GO
