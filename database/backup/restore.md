# Phục hồi CSDL DT02 (UC07)

Tài liệu đi kèm `backup.sql`. Mọi lệnh chạy bằng **tài khoản quản trị CSDL** (Windows Authentication),
không dùng `dt02_app` hay `dt02_migrator`, không dùng `sa` trong cấu hình ứng dụng.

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
Tên file có ngày giờ: `DT02_FULL_20261218_230000.bak`, `DT02_DIFF_...bak`, `DT02_LOG_...trn`.
Sau mỗi lần sao lưu, `backup.sql` chạy `RESTORE VERIFYONLY ... WITH CHECKSUM` để chắc file đọc được.

Muốn chạy định kỳ: dùng SQL Server Agent (bản Developer có sẵn) hoặc Windows Task Scheduler gọi đúng lệnh `sqlcmd` trên.

## 2. Thứ tự phục hồi

```
FULL (NORECOVERY)  ->  DIFF mới nhất sau FULL (NORECOVERY)  ->  các LOG sau DIFF theo thứ tự (STOPAT, NORECOVERY)
                   ->  RESTORE DATABASE ... WITH RECOVERY
```

* `NORECOVERY`: database còn ở trạng thái "đang phục hồi", chờ nạp tiếp bản sau.
* `RECOVERY`: kết thúc, database dùng được.
* `STOPAT`: dừng ở thời điểm trước sự cố (giờ của máy chủ SQL Server). **Kiểu dữ liệu:** SQL Server chỉ nhận
  biến `datetime`, `smalldatetime`, `char`, `varchar` cho `STOPAT`; **không nhận `datetime2`/`nvarchar`**.
  Vì vậy đoạn mã dưới khai báo `@Moc DATETIME`.
* `MOVE`: tên file logic và số file lấy từ **chính bản sao lưu** (`msdb.dbo.backupfile` của bản FULL,
  tương đương kết quả `RESTORE FILELISTONLY`), không lấy từ database đang chạy. Nhờ vậy vẫn phục hồi được
  khi `DT02` đã mất hẳn, và database nhiều file dữ liệu cũng được MOVE đủ.
* Luôn phục hồi sang **database mới** (`DT02_KhoiPhuc`), kiểm tra xong mới lấy dữ liệu về, không ghi đè `DT02` đang chạy.

Muốn tự xem danh sách file trong một bản sao lưu:

```sql
RESTORE FILELISTONLY FROM DISK = N'<đường dẫn file .bak>';
```

## 3. Kịch bản demo: "lỡ tay xóa" rồi phục hồi về thời điểm trước đó

**Bước 1.** Sao lưu FULL, rồi DIFF (có thể có giao dịch xen giữa):

```powershell
sqlcmd -S localhost -E -C -I -f 65001 -b -i database\backup\backup.sql -v DB=DT02 LOAI=FULL
```
```powershell
sqlcmd -S localhost -E -C -I -f 65001 -b -i database\backup\backup.sql -v DB=DT02 LOAI=DIFF
```

**Bước 2.** Ghi lại mốc thời gian, rồi giả lập sự cố (mở một tab truy vấn trên DT02 bằng tài khoản quản trị CSDL):

```sql
SELECT CONVERT(VARCHAR(23), GETDATE(), 126) AS MocTruocSuCo;   -- chép lại giá trị này, ví dụ 2026-12-18T23:57:34.120
WAITFOR DELAY '00:00:02';
DELETE FROM dbo.ThamSoHeThong WHERE TenThamSo = N'SO_NGAY_DOI_TRA';   -- "lỡ tay"
```

**Bước 3.** Sao lưu nhật ký (bản LOG này chứa cả thao tác xóa):

```powershell
sqlcmd -S localhost -E -C -I -f 65001 -b -i database\backup\backup.sql -v DB=DT02 LOAI=LOG
```

**Bước 4.** Phục hồi sang `DT02_KhoiPhuc`, dừng tại mốc ở bước 2. Đoạn T-SQL dưới đây tự tìm các file
FULL, DIFF, LOG phù hợp trong lịch sử sao lưu (`msdb`). Chỉ cần sửa `@Moc` (và `@Db`, `@DbMoi` nếu cần) rồi chạy:

```sql
USE master;
SET NOCOUNT ON;
DECLARE @Db     SYSNAME  = N'DT02',
        @DbMoi  SYSNAME  = N'DT02_KhoiPhuc',
        @Moc    DATETIME = '2026-12-18T23:57:34.120';   -- <-- mốc ở bước 2. Kiểu DATETIME (STOPAT không nhận DATETIME2)

DECLARE @FullId INT, @Full NVARCHAR(600), @FullLsn NUMERIC(25,0),
        @Diff NVARCHAR(600), @DiffLsn NUMERIC(25,0),
        @ThuMucData NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS NVARCHAR(400)),
        @ThuMucLog  NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultLogPath')  AS NVARCHAR(400)),
        @Move NVARCHAR(MAX), @Sql NVARCHAR(MAX);

-- 4.1 FULL gần nhất hoàn tất trước mốc
SELECT TOP (1) @FullId = s.backup_set_id, @Full = f.physical_device_name, @FullLsn = s.checkpoint_lsn
FROM msdb.dbo.backupset s JOIN msdb.dbo.backupmediafamily f ON f.media_set_id = s.media_set_id
WHERE s.database_name = @Db AND s.type = 'D' AND s.backup_finish_date <= @Moc
ORDER BY s.backup_finish_date DESC;
IF @Full IS NULL THROW 50301, N'Không có bản FULL nào trước mốc thời gian.', 1;

-- 4.2 DIFF gần nhất dựa trên FULL đó, hoàn tất trước mốc (có thể không có)
SELECT TOP (1) @Diff = f.physical_device_name, @DiffLsn = s.last_lsn
FROM msdb.dbo.backupset s JOIN msdb.dbo.backupmediafamily f ON f.media_set_id = s.media_set_id
WHERE s.database_name = @Db AND s.type = 'I' AND s.differential_base_lsn = @FullLsn AND s.backup_finish_date <= @Moc
ORDER BY s.backup_finish_date DESC;

-- 4.3 Mệnh đề MOVE cho TỪNG file có trong bản FULL (giống RESTORE FILELISTONLY):
--     file dữ liệu -> thư mục data mặc định, file log -> thư mục log mặc định, tên mới theo @DbMoi.
SELECT @Move = STRING_AGG(CONVERT(NVARCHAR(MAX),
           N'MOVE N' + QUOTENAME(bf.logical_name, '''') + N' TO N' + QUOTENAME(
               CASE WHEN bf.file_type = 'L' THEN @ThuMucLog ELSE @ThuMucData END
               + @DbMoi + N'_' + bf.logical_name + CASE WHEN bf.file_type = 'L' THEN N'.ldf' ELSE N'.mdf' END, '''')),
           N', ') WITHIN GROUP (ORDER BY bf.file_number)
FROM msdb.dbo.backupfile bf
WHERE bf.backup_set_id = @FullId AND bf.is_present = 1;
IF @Move IS NULL THROW 50302, N'Không đọc được danh sách file của bản FULL trong msdb.dbo.backupfile.', 1;

-- 4.4 Xóa bản phục hồi cũ (nếu có), rồi nạp FULL
IF DB_ID(@DbMoi) IS NOT NULL
BEGIN
    SET @Sql = N'ALTER DATABASE ' + QUOTENAME(@DbMoi) + N' SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE ' + QUOTENAME(@DbMoi) + N';';
    EXEC (@Sql);
END;
SET @Sql = N'RESTORE DATABASE ' + QUOTENAME(@DbMoi) + N' FROM DISK = @f WITH ' + @Move + N', NORECOVERY, REPLACE, CHECKSUM;';
EXEC sys.sp_executesql @Sql, N'@f NVARCHAR(600)', @Full;
PRINT N'Đã nạp FULL: ' + @Full;

-- 4.5 Nạp DIFF (nếu có)
IF @Diff IS NOT NULL
BEGIN
    SET @Sql = N'RESTORE DATABASE ' + QUOTENAME(@DbMoi) + N' FROM DISK = @f WITH NORECOVERY, CHECKSUM;';
    EXEC sys.sp_executesql @Sql, N'@f NVARCHAR(600)', @Diff;
    PRINT N'Đã nạp DIFF: ' + @Diff;
END;

-- 4.6 Các bản LOG sau FULL/DIFF, theo thứ tự LSN, tới bản đầu tiên hoàn tất sau mốc
DECLARE @Log NVARCHAR(600), @LogXong DATETIME, @TuLsn NUMERIC(25,0) = ISNULL(@DiffLsn, @FullLsn), @SoLog INT = 0;
DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT f.physical_device_name, s.backup_finish_date
    FROM msdb.dbo.backupset s JOIN msdb.dbo.backupmediafamily f ON f.media_set_id = s.media_set_id
    WHERE s.database_name = @Db AND s.type = 'L' AND s.last_lsn > @TuLsn
    ORDER BY s.first_lsn;
OPEN c;
FETCH NEXT FROM c INTO @Log, @LogXong;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @Sql = N'RESTORE LOG ' + QUOTENAME(@DbMoi) + N' FROM DISK = @f WITH STOPAT = @moc, NORECOVERY, CHECKSUM;';
    EXEC sys.sp_executesql @Sql, N'@f NVARCHAR(600), @moc DATETIME', @Log, @Moc;   -- @moc kiểu DATETIME
    SET @SoLog += 1;
    PRINT N'Đã nạp LOG: ' + @Log;
    IF @LogXong >= @Moc BREAK;          -- bản này đã chứa mốc thời gian
    FETCH NEXT FROM c INTO @Log, @LogXong;
END;
CLOSE c; DEALLOCATE c;
IF @SoLog = 0 PRINT N'Cảnh báo: không có bản LOG nào sau FULL/DIFF, chỉ phục hồi được tới lúc sao lưu FULL/DIFF.';

-- 4.7 Kết thúc phục hồi
SET @Sql = N'RESTORE DATABASE ' + QUOTENAME(@DbMoi) + N' WITH RECOVERY;';
EXEC (@Sql);
PRINT N'Phục hồi xong ' + @DbMoi + N' tại thời điểm ' + CONVERT(NVARCHAR(30), @Moc, 121);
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

## 4. Phục hồi toàn bộ DT02 (sự cố nặng)

Chỉ làm khi `DT02` hỏng hoàn toàn. Trước hết sao lưu phần đuôi nhật ký nếu còn được:
`BACKUP LOG DT02 TO DISK = N'...\DT02_TAIL.trn' WITH NORECOVERY;`
Sau đó chạy đoạn T-SQL ở bước 4 với `@DbMoi = N'DT02'` (đoạn này dùng `REPLACE`; tên file mới là `DT02_<tên logic>.mdf/.ldf`),
rồi chạy lại `database/security/roles_permissions.sql` (lần 2) để user `dt02_app`, `dt02_migrator` khớp với login trên máy.

## 5. Lưu ý

* File `.bak`, `.trn` **không** đưa lên GitHub (có dữ liệu, dung lượng lớn).
* `RESTORE VERIFYONLY` trong `backup.sql` chỉ kiểm tra file đọc được; cách chắc chắn nhất là phục hồi thử sang `DT02_KhoiPhuc` định kỳ.
* Phục hồi về thời điểm chỉ làm được trong khoảng có chuỗi bản LOG liên tục kể từ bản FULL.
* Đã chạy thử toàn bộ kịch bản (FULL → DIFF → xóa → LOG → phục hồi STOPAT) trên database nháp; bản phục hồi còn dòng
  `SO_NGAY_DOI_TRA`, database gốc thì mất, đúng như mong đợi.
