-- ============================================================================
-- database/backup/backup.sql  |  DT02 - Sao lưu CSDL (UC07)  |  Lê Trung Phúc
--
-- Chạy bằng tài khoản quản trị (Windows Authentication hoặc sa), KHÔNG dùng dt02_app / dt02_migrator:
--   sqlcmd -S localhost -E -C -I -f 65001 -b -i database\backup\backup.sql -v DB=DT02 LOAI=FULL
--
--   LOAI = FULL : sao lưu toàn phần (ví dụ mỗi tuần)
--   LOAI = DIFF : sao lưu khác biệt so với bản FULL gần nhất (ví dụ mỗi ngày)
--   LOAI = LOG  : sao lưu nhật ký giao dịch (ví dụ mỗi 15 phút) -> cho phép phục hồi về một thời điểm
-- File được ghi vào thư mục sao lưu mặc định của SQL Server (SERVERPROPERTY('InstanceDefaultBackupPath')),
-- nơi tài khoản dịch vụ SQL Server chắc chắn có quyền ghi. Đường dẫn file được in ra sau khi sao lưu.
-- Tên file có kèm thời gian nên các bản sao lưu không ghi đè nhau. Cách phục hồi: xem restore.md.
-- File .bak/.trn KHÔNG đưa lên GitHub.
-- ============================================================================
SET NOCOUNT ON;
USE master;
GO

DECLARE @Db SYSNAME = N'$(DB)', @Loai NVARCHAR(4) = UPPER(N'$(LOAI)'), @Thumuc NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultBackupPath') AS NVARCHAR(400));
DECLARE @Moc NVARCHAR(20) = FORMAT(SYSDATETIME(), N'yyyyMMdd_HHmmss');
DECLARE @File NVARCHAR(600), @Ten NVARCHAR(128), @Sql NVARCHAR(MAX);

IF DB_ID(@Db) IS NULL THROW 50201, N'Không tìm thấy database cần sao lưu.', 1;
IF @Loai NOT IN (N'FULL', N'DIFF', N'LOG') THROW 50202, N'LOAI phải là FULL, DIFF hoặc LOG.', 1;
IF RIGHT(@Thumuc, 1) IN (N'\', N'/') SET @Thumuc = LEFT(@Thumuc, LEN(@Thumuc) - 1);

-- DIFF và LOG cần đã có một bản FULL trước đó
IF @Loai IN (N'DIFF', N'LOG')
   AND NOT EXISTS (SELECT 1 FROM msdb.dbo.backupset WHERE database_name = @Db AND type = 'D')
    THROW 50203, N'Chưa có bản sao lưu FULL nào. Chạy LOAI=FULL trước.', 1;
-- Sao lưu nhật ký cần recovery model FULL (roles_permissions.sql đã đặt)
IF @Loai = N'LOG' AND DATABASEPROPERTYEX(@Db, N'Recovery') <> N'FULL'
    THROW 50204, N'Database không ở recovery model FULL nên không sao lưu nhật ký được.', 1;

SET @File = CONCAT(@Thumuc, N'\', @Db, N'_', @Loai, N'_', @Moc, CASE WHEN @Loai = N'LOG' THEN N'.trn' ELSE N'.bak' END);
SET @Ten  = CONCAT(@Db, N' ', @Loai, N' ', @Moc);

-- COMPRESSION có ở bản Developer / Enterprise / Standard; CHECKSUM để phát hiện file hỏng khi phục hồi
SET @Sql = CASE @Loai
    WHEN N'FULL' THEN N'BACKUP DATABASE ' + QUOTENAME(@Db) + N' TO DISK = @File WITH INIT, COMPRESSION, CHECKSUM, NAME = @Ten, STATS = 25;'
    WHEN N'DIFF' THEN N'BACKUP DATABASE ' + QUOTENAME(@Db) + N' TO DISK = @File WITH DIFFERENTIAL, INIT, COMPRESSION, CHECKSUM, NAME = @Ten;'
    ELSE              N'BACKUP LOG '      + QUOTENAME(@Db) + N' TO DISK = @File WITH INIT, COMPRESSION, CHECKSUM, NAME = @Ten;'
END;
EXEC sys.sp_executesql @Sql, N'@File NVARCHAR(600), @Ten NVARCHAR(128)', @File = @File, @Ten = @Ten;

-- Kiểm tra file vừa tạo đọc được
RESTORE VERIFYONLY FROM DISK = @File WITH CHECKSUM;
PRINT CONCAT(N'Đã sao lưu ', @Loai, N': ', @File);
GO

-- Lịch sử sao lưu gần nhất (dùng để chọn file khi phục hồi)
SELECT TOP (10) bs.backup_finish_date AS HoanTatLuc,
       CASE bs.type WHEN 'D' THEN N'FULL' WHEN 'I' THEN N'DIFF' WHEN 'L' THEN N'LOG' END AS Loai,
       CAST(bs.compressed_backup_size / 1048576.0 AS DECIMAL(10,2)) AS DungLuongMB,
       bmf.physical_device_name AS TepSaoLuu
FROM msdb.dbo.backupset bs
JOIN msdb.dbo.backupmediafamily bmf ON bmf.media_set_id = bs.media_set_id
WHERE bs.database_name = N'$(DB)'
ORDER BY bs.backup_finish_date DESC;
GO
