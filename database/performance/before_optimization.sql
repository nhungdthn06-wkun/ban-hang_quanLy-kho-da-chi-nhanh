-- ============================================================================
-- database/performance/before_optimization.sql  |  DT02 - Đo hiệu năng TRƯỚC khi tối ưu  |  Lê Trung Phúc
--
-- Chạy trên CSDL phát triển có dữ liệu mẫu lớn (40.000 hóa đơn, 120.000 dòng chi tiết):
--   sqlcmd -S localhost -E -C -I -f 65001 -d DT02 -i database\performance\before_optimization.sql
-- Rồi chạy after_optimization.sql và so sánh cột SoTrangDoc (logical reads).
--
-- File này XÓA các chỉ mục tối ưu (nếu đã có) để đo trạng thái "chưa tối ưu".
-- after_optimization.sql tạo lại chúng. Không chạy file này trên CSDL đang dùng thật.
--
-- Muốn xem kế hoạch thực thi: VS Code (mssql) bấm "Explain" / SSMS bấm Ctrl+M rồi chạy từng truy vấn Q1..Q4.
-- Trước tối ưu kỳ vọng thấy Clustered Index SCAN (đọc cả bảng).
-- ============================================================================
SET NOCOUNT ON;
GO

-- ---------------------------------------------------------------- Bỏ các chỉ mục tối ưu
DROP INDEX IF EXISTS IX_HoaDon_Kho_NgayLap         ON dbo.HoaDon;
DROP INDEX IF EXISTS IX_HoaDon_NgayThanhToan       ON dbo.HoaDon;
DROP INDEX IF EXISTS IX_ChiTietHoaDon_MaSP         ON dbo.ChiTietHoaDon;
DROP INDEX IF EXISTS IX_GiaoDichTonKho_SP_Kho_Ngay ON dbo.GiaoDichTonKho;
DROP INDEX IF EXISTS IX_TonKho_MaKho               ON dbo.TonKho;
DROP INDEX IF EXISTS IX_PhieuNhap_Kho_TrangThai    ON dbo.PhieuNhap;
DROP INDEX IF EXISTS IX_PhanCongKho_MaKho          ON dbo.PhanCongKho;
DROP INDEX IF EXISTS IX_Kho_MaChiNhanh             ON dbo.Kho;
DROP INDEX IF EXISTS IX_NhatKy_TenBang_ThoiGian    ON dbo.NhatKyKiemToan;
GO

-- ---------------------------------------------------------------- Đo 4 truy vấn tiêu biểu
-- Số trang đọc lấy từ sys.dm_exec_requests của chính phiên này (giống "logical reads" của SET STATISTICS IO).
IF OBJECT_ID(N'tempdb..#DoLuong') IS NOT NULL DROP TABLE #DoLuong;
CREATE TABLE #DoLuong (TruyVan NVARCHAR(120), SoTrangDoc BIGINT, ThoiGianMs INT);
GO
DECLARE @r BIGINT, @t DATETIME2, @Tong DECIMAL(18,2), @SL DECIMAL(18,3), @Dem INT;

-- Q1. UC17: doanh thu một kho trong một tháng (lọc MaKho + khoảng NgayLap)
SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @Tong = SUM(TongTien), @Dem = COUNT(*)
FROM dbo.HoaDon
WHERE MaKho = N'KHO01' AND NgayLap >= '2026-03-01' AND NgayLap < '2026-04-01' AND TrangThai <> N'NHAP';
INSERT INTO #DoLuong SELECT N'Q1 Doanh thu 1 kho trong 1 tháng', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME())
FROM sys.dm_exec_requests WHERE session_id = @@SPID;

-- Q2. UC17: tổng số lượng đã bán của một sản phẩm (sản phẩm bán chạy)
SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @SL = SUM(SoLuong) FROM dbo.ChiTietHoaDon WHERE MaSP = N'SP005';
INSERT INTO #DoLuong SELECT N'Q2 Số lượng bán của 1 sản phẩm', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME())
FROM sys.dm_exec_requests WHERE session_id = @@SPID;

-- Q3. UC14: lịch sử biến động của một sản phẩm tại một kho
SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @Dem = COUNT(*), @SL = MAX(SoDuSau)
FROM dbo.GiaoDichTonKho WHERE MaSP = N'SP002' AND MaKho = N'KHO01' AND NgayGiaoDich >= '2026-03-01';
INSERT INTO #DoLuong SELECT N'Q3 Lịch sử tồn 1 sản phẩm tại 1 kho', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME())
FROM sys.dm_exec_requests WHERE session_id = @@SPID;

-- Q4. UC17: doanh thu toàn hệ thống trong một tuần theo ngày thanh toán
SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @Tong = SUM(TongTien), @Dem = COUNT(*)
FROM dbo.HoaDon WHERE NgayThanhToan >= '2026-05-01' AND NgayThanhToan < '2026-05-08';
INSERT INTO #DoLuong SELECT N'Q4 Doanh thu toàn hệ thống 1 tuần', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME())
FROM sys.dm_exec_requests WHERE session_id = @@SPID;
GO

SELECT N'TRƯỚC tối ưu' AS GiaiDoan, TruyVan, SoTrangDoc, ThoiGianMs FROM #DoLuong;
GO

-- ---------------------------------------------------------------- Chạy lại với STATISTICS IO để chụp màn hình cho báo cáo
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
