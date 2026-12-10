-- ============================================================================
-- database/performance/after_optimization.sql  |  DT02 - Tạo chỉ mục và đo SAU tối ưu  |  Lê Trung Phúc
--
--   sqlcmd -S localhost -E -C -I -f 65001 -d DT02 -i database\performance\after_optimization.sql
-- Chạy sau before_optimization.sql; so sánh cột SoTrangDoc của hai lần chạy.
-- File chạy lại nhiều lần vẫn an toàn (chỉ tạo chỉ mục nếu chưa có).
-- Sau tối ưu kỳ vọng thấy Index SEEK trên chỉ mục mới thay cho Clustered Index Scan.
-- ============================================================================
SET NOCOUNT ON;
GO

-- ---------------------------------------------------------------- Tạo chỉ mục
-- 1. Q1, UC17: doanh thu theo kho và khoảng ngày lập. INCLUDE để không phải đọc lại bảng gốc (covering index).
IF INDEXPROPERTY(OBJECT_ID(N'dbo.HoaDon'), N'IX_HoaDon_Kho_NgayLap', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_HoaDon_Kho_NgayLap ON dbo.HoaDon (MaKho, NgayLap) INCLUDE (TongTien, TrangThai);
-- 2. Q4, vw_DoanhThuNgay: doanh thu toàn hệ thống theo ngày thanh toán.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.HoaDon'), N'IX_HoaDon_NgayThanhToan', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_HoaDon_NgayThanhToan ON dbo.HoaDon (NgayThanhToan) INCLUDE (MaKho, NguoiLap, TongTien, TrangThai);
-- 3. Q2, UC17: sản phẩm bán chạy / tổng bán theo SKU. Khóa chính (MaHoaDon, MaSP) không giúp lọc theo MaSP.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.ChiTietHoaDon'), N'IX_ChiTietHoaDon_MaSP', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_ChiTietHoaDon_MaSP ON dbo.ChiTietHoaDon (MaSP) INCLUDE (SoLuong, DonGiaBan);
-- 4. Q3, UC14: lịch sử biến động theo sản phẩm, kho, thời gian; cũng giúp vw_KiemTraNhatQuanTon, vw_HangChamLuanChuyen.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.GiaoDichTonKho'), N'IX_GiaoDichTonKho_SP_Kho_Ngay', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_GiaoDichTonKho_SP_Kho_Ngay ON dbo.GiaoDichTonKho (MaSP, MaKho, NgayGiaoDich)
        INCLUDE (LoaiGiaoDich, SoLuongThayDoi, SoDuSau);
-- 5. UC14, UC17: tồn kho theo kho (khóa chính bắt đầu bằng MaSP nên lọc theo MaKho phải quét).
IF INDEXPROPERTY(OBJECT_ID(N'dbo.TonKho'), N'IX_TonKho_MaKho', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_TonKho_MaKho ON dbo.TonKho (MaKho) INCLUDE (SoLuongTon);
-- 6. UC10: danh sách phiếu nhập chờ duyệt theo kho.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.PhieuNhap'), N'IX_PhieuNhap_Kho_TrangThai', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_PhieuNhap_Kho_TrangThai ON dbo.PhieuNhap (MaKho, TrangThai) INCLUDE (NgayLap, NguoiLap);
-- 7. BR09: fn_KhoDuocXem, fn_LaQuanLyKho tra phân công theo kho.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.PhanCongKho'), N'IX_PhanCongKho_MaKho', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_PhanCongKho_MaKho ON dbo.PhanCongKho (MaKho) INCLUDE (LoaiPhanCong);
-- 8. Khóa ngoại Kho -> ChiNhanh (SQL Server không tự tạo chỉ mục cho khóa ngoại).
IF INDEXPROPERTY(OBJECT_ID(N'dbo.Kho'), N'IX_Kho_MaChiNhanh', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_Kho_MaChiNhanh ON dbo.Kho (MaChiNhanh);
-- 9. UC06: màn hình nhật ký lọc theo bảng và thời gian.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.NhatKyKiemToan'), N'IX_NhatKy_TenBang_ThoiGian', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_NhatKy_TenBang_ThoiGian ON dbo.NhatKyKiemToan (TenBang, ThoiGian);
GO

-- ---------------------------------------------------------------- Đo lại đúng 4 truy vấn như before_optimization.sql
IF OBJECT_ID(N'tempdb..#DoLuong') IS NOT NULL DROP TABLE #DoLuong;
CREATE TABLE #DoLuong (TruyVan NVARCHAR(120), SoTrangDoc BIGINT, ThoiGianMs INT);
GO
DECLARE @r BIGINT, @t DATETIME2, @Tong DECIMAL(18,2), @SL DECIMAL(18,3), @Dem INT;

SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @Tong = SUM(TongTien), @Dem = COUNT(*)
FROM dbo.HoaDon
WHERE MaKho = N'KHO01' AND NgayLap >= '2026-03-01' AND NgayLap < '2026-04-01' AND TrangThai <> N'NHAP';
INSERT INTO #DoLuong SELECT N'Q1 Doanh thu 1 kho trong 1 tháng', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME())
FROM sys.dm_exec_requests WHERE session_id = @@SPID;

SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @SL = SUM(SoLuong) FROM dbo.ChiTietHoaDon WHERE MaSP = N'SP005';
INSERT INTO #DoLuong SELECT N'Q2 Số lượng bán của 1 sản phẩm', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME())
FROM sys.dm_exec_requests WHERE session_id = @@SPID;

SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @Dem = COUNT(*), @SL = MAX(SoDuSau)
FROM dbo.GiaoDichTonKho WHERE MaSP = N'SP002' AND MaKho = N'KHO01' AND NgayGiaoDich >= '2026-03-01';
INSERT INTO #DoLuong SELECT N'Q3 Lịch sử tồn 1 sản phẩm tại 1 kho', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME())
FROM sys.dm_exec_requests WHERE session_id = @@SPID;

SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @Tong = SUM(TongTien), @Dem = COUNT(*)
FROM dbo.HoaDon WHERE NgayThanhToan >= '2026-05-01' AND NgayThanhToan < '2026-05-08';
INSERT INTO #DoLuong SELECT N'Q4 Doanh thu toàn hệ thống 1 tuần', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME())
FROM sys.dm_exec_requests WHERE session_id = @@SPID;
GO

SELECT N'SAU tối ưu' AS GiaiDoan, TruyVan, SoTrangDoc, ThoiGianMs FROM #DoLuong;
GO

SET STATISTICS IO ON;
GO
SELECT CAST(NgayLap AS DATE) AS Ngay, COUNT(*) AS SoHoaDon, SUM(TongTien) AS DoanhThu
FROM dbo.HoaDon
WHERE MaKho = N'KHO01' AND NgayLap >= '2026-03-01' AND NgayLap < '2026-04-01' AND TrangThai <> N'NHAP'
GROUP BY CAST(NgayLap AS DATE)
ORDER BY Ngay;
GO
SET STATISTICS IO OFF;
GO

-- Danh sách chỉ mục tối ưu đang có (đưa vào báo cáo)
SELECT OBJECT_NAME(i.object_id) AS Bang, i.name AS ChiMuc, i.type_desc
FROM sys.indexes i
WHERE i.name LIKE N'IX[_]%' AND OBJECTPROPERTY(i.object_id, N'IsUserTable') = 1
ORDER BY Bang, ChiMuc;
GO
