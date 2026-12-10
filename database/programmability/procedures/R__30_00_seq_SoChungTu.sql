-- procedures/R__30_00_seq_SoChungTu.sql  |  DT02 - Lập trình CSDL (Lê Trung Phúc)
-- Flyway repeatable migration: chạy lại mỗi khi nội dung file thay đổi.
-- Sequence sinh số chứng từ cho mọi thủ tục *_Tao (PN100001, HD100002...).
-- Bắt đầu từ 100001 để không trùng số chứng từ của dữ liệu mẫu (PN001, HD000001...).
-- Dùng IF NOT EXISTS vì file repeatable có thể chạy lại nhiều lần: không được reset sequence.
IF NOT EXISTS (SELECT 1 FROM sys.sequences WHERE name = N'seq_SoChungTu' AND schema_id = SCHEMA_ID(N'dbo'))
    CREATE SEQUENCE dbo.seq_SoChungTu AS INT START WITH 100001 INCREMENT BY 1;
GO
