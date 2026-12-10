# Phục hồi CSDL DT02 (UC07)

Tài liệu đi kèm `backup.sql`. Mọi lệnh chạy bằng **tài khoản quản trị** (Windows Authentication hoặc `sa`),
không dùng `dt02_app` hay `dt02_migrator`.

## 1. Chiến lược sao lưu

| Loại | Lệnh | Tần suất gợi ý | Dùng để |
|---|---|---|---|
| FULL | `-v DB=DT02 LOAI=FULL` | mỗi tuần | điểm xuất phát của mọi lần phục hồi |
| DIFF | `-v DB=DT02 LOAI=DIFF` | mỗi ngày | rút ngắn thời gian phục hồi (chỉ cần FULL + DIFF mới nhất) |
| LOG  | `-v DB=DT02 LOAI=LOG`  | mỗi 15 phút | phục hồi về **một thời điểm** bất kỳ (point-in-time) |

```powershell
sqlcmd -S localhost -E -C -I -f 65001 -b -i database\backup\backup.sql -v DB=DT02 LOAI=FULL
```

Điều kiện: database ở recovery model `FULL` (`roles_permissions.sql` đã đặt sẵn).
File nằm trong thư mục sao lưu mặc định của SQL Server, ví dụ
`C:\Program Files\Microsoft SQL Server\MSSQL16.MSSQLSERVER\MSSQL\Backup` (SQL Server 2022).
Tên file có ngày giờ: `DT02_FULL_20261206_230000.bak`, `DT02_LOG_20261206_231500.trn`.

Muốn chạy định kỳ: dùng SQL Server Agent (bản Developer có sẵn) hoặc Windows Task Scheduler gọi đúng lệnh `sqlcmd` trên.

## 2. Thứ tự phục hồi

```
FULL (NORECOVERY)  ->  DIFF mới nhất sau FULL (NORECOVERY)  ->  các LOG sau DIFF theo thứ tự (NORECOVERY)
                   ->  LOG cuối cùng WITH STOPAT = '<thời điểm>' , RECOVERY
```

* `NORECOVERY`: database còn ở trạng thái "đang phục hồi", chờ nạp tiếp bản sau.
* `RECOVERY`: kết thúc, database dùng được.
* `STOPAT`: dừng ở thời điểm trước sự cố (theo giờ của máy chủ SQL Server).
* Luôn phục hồi sang **database mới** (`DT02_KhoiPhuc`), kiểm tra xong mới lấy dữ liệu về, không ghi đè `DT02` đang chạy.

## 3. Kịch bản demo: "lỡ tay xóa" rồi phục hồi về thời điểm trước đó

**Bước 1.** Sao lưu FULL (và DIFF nếu muốn):

```powershell
sqlcmd -S localhost -E -C -I -f 65001 -b -i database\backup\backup.sql -v DB=DT02 LOAI=FULL
```

**Bước 2.** Ghi lại mốc thời gian, rồi giả lập sự cố (mở một tab truy vấn trên DT02):

```sql
SELECT SYSDATETIME() AS MocTruocSuCo;          -- chép lại giá trị này, ví dụ 2026-12-06 23:57:34
WAITFOR DELAY '00:00:02';
DELETE FROM dbo.ThamSoHeThong WHERE TenThamSo = N'SO_NGAY_DOI_TRA';   -- "lỡ tay"
```

**Bước 3.** Sao lưu nhật ký (bản LOG này chứa cả thao tác xóa):

```powershell
sqlcmd -S localhost -E -C -I -f 65001 -b -i database\backup\backup.sql -v DB=DT02 LOAI=LOG
```

**Bước 4.** Phục hồi sang `DT02_KhoiPhuc`, dừng tại mốc ở bước 2. Đoạn T-SQL dưới đây tự tìm các file
FULL, DIFF, LOG phù hợp trong lịch sử sao lưu (`msdb`). Chỉ cần sửa `@Moc` và chạy trên `master`:

```sql
USE master;
DECLARE @Db     SYSNAME   = N'DT02',
        @DbMoi  SYSNAME   = N'DT02_KhoiPhuc',
        @Moc    DATETIME2 = '2026-12-06T23:57:34';      -- <-- mốc thời gian ở bước 2

DECLARE @Full NVARCHAR(600), @FullLsn NUMERIC(25,0), @FullXong DATETIME,
        @Diff NVARCHAR(600), @DiffLsn NUMERIC(25,0),
        @Mdf NVARCHAR(600), @Ldf NVARCHAR(600), @TenData SYSNAME, @TenLog SYSNAME, @Sql NVARCHAR(MAX);

-- FULL gần nhất hoàn tất trước mốc
SELECT TOP (1) @Full = f.physical_device_name, @FullLsn = s.checkpoint_lsn, @FullXong = s.backup_finish_date
FROM msdb.dbo.backupset s JOIN msdb.dbo.backupmediafamily f ON f.media_set_id = s.media_set_id
WHERE s.database_name = @Db AND s.type = 'D' AND s.backup_finish_date <= @Moc
ORDER BY s.backup_finish_date DESC;
IF @Full IS NULL THROW 50301, N'Không có bản FULL nào trước mốc thời gian.', 1;

-- DIFF gần nhất dựa trên FULL đó, hoàn tất trước mốc (có thể không có)
SELECT TOP (1) @Diff = f.physical_device_name, @DiffLsn = s.last_lsn
FROM msdb.dbo.backupset s JOIN msdb.dbo.backupmediafamily f ON f.media_set_id = s.media_set_id
WHERE s.database_name = @Db AND s.type = 'I' AND s.differential_base_lsn = @FullLsn AND s.backup_finish_date <= @Moc
ORDER BY s.backup_finish_date DESC;

-- Tên file logic để MOVE sang file vật lý mới
SELECT @TenData = name FROM sys.master_files WHERE database_id = DB_ID(@Db) AND type = 0;
SELECT @TenLog  = name FROM sys.master_files WHERE database_id = DB_ID(@Db) AND type = 1;
SET @Mdf = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS NVARCHAR(400)) + @DbMoi + N'.mdf';
SET @Ldf = CAST(SERVERPROPERTY('InstanceDefaultLogPath')  AS NVARCHAR(400)) + @DbMoi + N'_log.ldf';

IF DB_ID(@DbMoi) IS NOT NULL
BEGIN
    SET @Sql = N'ALTER DATABASE ' + QUOTENAME(@DbMoi) + N' SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE ' + QUOTENAME(@DbMoi) + N';';
    EXEC (@Sql);
END;

SET @Sql = N'RESTORE DATABASE ' + QUOTENAME(@DbMoi) + N' FROM DISK = @f WITH MOVE @d TO @mdf, MOVE @l TO @ldf, NORECOVERY, REPLACE;';
EXEC sys.sp_executesql @Sql, N'@f NVARCHAR(600), @d SYSNAME, @mdf NVARCHAR(600), @l SYSNAME, @ldf NVARCHAR(600)',
     @Full, @TenData, @Mdf, @TenLog, @Ldf;
PRINT N'Đã nạp FULL: ' + @Full;

IF @Diff IS NOT NULL
BEGIN
    SET @Sql = N'RESTORE DATABASE ' + QUOTENAME(@DbMoi) + N' FROM DISK = @f WITH NORECOVERY;';
    EXEC sys.sp_executesql @Sql, N'@f NVARCHAR(600)', @Diff;
    PRINT N'Đã nạp DIFF: ' + @Diff;
END;

-- Các bản LOG sau FULL/DIFF, theo thứ tự, tới bản đầu tiên vượt qua mốc
DECLARE @Log NVARCHAR(600), @LogFirst NUMERIC(25,0), @LogXong DATETIME,
        @TuLsn NUMERIC(25,0) = ISNULL(@DiffLsn, @FullLsn);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT f.physical_device_name, s.first_lsn, s.backup_finish_date
    FROM msdb.dbo.backupset s JOIN msdb.dbo.backupmediafamily f ON f.media_set_id = s.media_set_id
    WHERE s.database_name = @Db AND s.type = 'L' AND s.last_lsn > @TuLsn
    ORDER BY s.first_lsn;
OPEN c;
FETCH NEXT FROM c INTO @Log, @LogFirst, @LogXong;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @Sql = N'RESTORE LOG ' + QUOTENAME(@DbMoi) + N' FROM DISK = @f WITH STOPAT = @moc, NORECOVERY;';
    EXEC sys.sp_executesql @Sql, N'@f NVARCHAR(600), @moc DATETIME2', @Log, @Moc;
    PRINT N'Đã nạp LOG: ' + @Log;
    IF @LogXong >= @Moc BREAK;          -- bản này đã chứa mốc thời gian
    FETCH NEXT FROM c INTO @Log, @LogFirst, @LogXong;
END;
CLOSE c; DEALLOCATE c;

SET @Sql = N'RESTORE DATABASE ' + QUOTENAME(@DbMoi) + N' WITH RECOVERY;';
EXEC (@Sql);
PRINT N'Phục hồi xong ' + @DbMoi + N' tại thời điểm ' + CONVERT(NVARCHAR(30), @Moc, 120);
```

**Bước 5.** So sánh và lấy dữ liệu về:

```sql
-- DT02 đã mất dòng, DT02_KhoiPhuc vẫn còn
SELECT N'DT02' AS CSDL, * FROM DT02.dbo.ThamSoHeThong          WHERE TenThamSo = N'SO_NGAY_DOI_TRA'
UNION ALL
SELECT N'DT02_KhoiPhuc', * FROM DT02_KhoiPhuc.dbo.ThamSoHeThong WHERE TenThamSo = N'SO_NGAY_DOI_TRA';

-- Chép dòng bị xóa từ bản phục hồi về DT02
INSERT INTO DT02.dbo.ThamSoHeThong (TenThamSo, GiaTri, MoTa)
SELECT TenThamSo, GiaTri, MoTa FROM DT02_KhoiPhuc.dbo.ThamSoHeThong k
WHERE k.TenThamSo = N'SO_NGAY_DOI_TRA'
  AND NOT EXISTS (SELECT 1 FROM DT02.dbo.ThamSoHeThong d WHERE d.TenThamSo = k.TenThamSo);

-- Xong thì xóa bản phục hồi
-- DROP DATABASE DT02_KhoiPhuc;
```

## 4. Phục hồi toàn bộ DT02 (sự cố nặng, mất cả database)

Chỉ làm khi `DT02` hỏng hoàn toàn. Trước hết sao lưu phần đuôi nhật ký nếu còn được:
`BACKUP LOG DT02 TO DISK = N'...\DT02_TAIL.trn' WITH NORECOVERY;`
Sau đó chạy đoạn T-SQL ở bước 4 với `@DbMoi = N'DT02'` (đoạn này dùng `REPLACE`), rồi chạy lại
`database/security/roles_permissions.sql` để chắc chắn user `dt02_app`, `dt02_migrator` khớp với login trên máy.

## 5. Lưu ý

* File `.bak`, `.trn` **không** đưa lên GitHub (có dữ liệu thật, dung lượng lớn).
* `RESTORE VERIFYONLY` trong `backup.sql` chỉ kiểm tra file đọc được; cách chắc chắn nhất là phục hồi thử sang `DT02_KhoiPhuc` định kỳ.
* Phục hồi về thời điểm chỉ làm được trong khoảng có bản LOG liên tục kể từ bản FULL.
