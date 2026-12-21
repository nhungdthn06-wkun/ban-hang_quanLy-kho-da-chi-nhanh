-- ============================================================================
-- database/performance/before_optimization.sql  |  DT02 - Công cụ benchmark TRƯỚC tối ưu  |  Lê Trung Phúc
--
-- LƯU Ý QUAN TRỌNG:
--   * File này (cùng với after_optimization.sql) CHỈ LÀ CÔNG CỤ BENCHMARK trên CSDL phát triển/thử nghiệm,
--     KHÔNG dùng như migration triển khai chính thức và KHÔNG chạy trên CSDL đang dùng thật.
--
-- Chạy trên CSDL phát triển đã nạp seed của nhóm (35.000 hóa đơn, ~105.000 dòng GiaoDichTonKho):
--   sqlcmd -S localhost -E -C -I -f 65001 -b -d DT02 -i database\performance\before_optimization.sql
-- Rồi chạy after_optimization.sql: file đó tạo lại tập chỉ mục benchmark, đo lại ĐÚNG 4 truy vấn với ĐÚNG tham số,
-- và in bảng so sánh trước/sau.
--
-- File này XÓA 9 chỉ mục benchmark (nếu có) để đo trạng thái "chưa tối ưu". Không chạy trên CSDL đang dùng thật.
-- Kết quả đo được lưu tạm trong tempdb.dbo.DT02_KetQuaDoHieuNang (mất khi khởi động lại SQL Server).
-- Xem kế hoạch thực thi: SSMS bấm Ctrl+M (Include Actual Execution Plan) rồi chạy file.
-- Trước tối ưu kỳ vọng thấy Clustered Index SCAN (đọc cả bảng).
-- Quy ước hóa đơn bán hàng hợp lệ: TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA') (loại trừ NHAP, DA_HUY, CHO_DUYET_DOI_TRA).
-- ============================================================================
SET NOCOUNT ON;
GO

-- ---------------------------------------------------------------- Bỏ các chỉ mục tối ưu
DROP INDEX IF EXISTS IX_HoaDon_Kho_NgayLap ON dbo.HoaDon;
DROP INDEX IF EXISTS IX_HoaDon_NgayThanhToan ON dbo.HoaDon;
DROP INDEX IF EXISTS IX_ChiTietHoaDon_MaSP ON dbo.ChiTietHoaDon;
DROP INDEX IF EXISTS IX_GiaoDichTonKho_SP_Kho_Ngay ON dbo.GiaoDichTonKho;
DROP INDEX IF EXISTS IX_TonKho_MaKho ON dbo.TonKho;
DROP INDEX IF EXISTS IX_PhieuNhap_Kho_TrangThai ON dbo.PhieuNhap;
DROP INDEX IF EXISTS IX_PhanCongKho_MaKho ON dbo.PhanCongKho;
DROP INDEX IF EXISTS IX_Kho_MaChiNhanh ON dbo.Kho;
DROP INDEX IF EXISTS IX_NhatKy_TenBang_ThoiGian ON dbo.NhatKyKiemToan;
GO

-- ---------------------------------------------------------------- Tham số đo: CỐ ĐỊNH theo dữ liệu, giống hệt nhau ở hai file
-- Seed của nhóm sinh ngày tương đối theo GETDATE(), nên không ghi cứng ngày. Lấy:
--   @Thang = tháng trọn vẹn gần nhất trước tháng có hóa đơn mới nhất; @Tuan = 7 ngày kết thúc 30 ngày trước hóa đơn mới nhất.
-- Kho KHO01, sản phẩm SP005 (Q2), SP002 tại KHO01 (Q3): đều có trong seed.
IF OBJECT_ID(N'tempdb..#ThamSo') IS NOT NULL DROP TABLE #ThamSo;
SELECT DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(MAX(NgayLap)), MONTH(MAX(NgayLap)), 1)) AS TuNgayThang,
       DATEFROMPARTS(YEAR(MAX(NgayLap)), MONTH(MAX(NgayLap)), 1)                    AS DenNgayThang,
       DATEADD(DAY, -37, CAST(MAX(NgayLap) AS DATE))                                AS TuNgayTuan,
       DATEADD(DAY, -30, CAST(MAX(NgayLap) AS DATE))                                AS DenNgayTuan,
       DATEADD(MONTH, -3, CAST(MAX(NgayLap) AS DATE))                               AS TuNgayLichSu
INTO #ThamSo FROM dbo.HoaDon
WHERE TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA');
SELECT * FROM #ThamSo;
GO

IF OBJECT_ID(N'tempdb..#DoLuong') IS NOT NULL DROP TABLE #DoLuong;
CREATE TABLE #DoLuong (STT INT, TruyVan NVARCHAR(120), SoTrangDoc BIGINT, ThoiGianMs INT, SoDong INT);
GO
-- Mỗi truy vấn chạy với SET STATISTICS IO, TIME ON (xem tab Messages: "logical reads", "CPU time / elapsed time"),
-- đồng thời lấy số trang đọc của chính phiên từ sys.dm_exec_requests để in bảng so sánh.
-- OPTION (RECOMPILE): bộ tối ưu nhìn thấy giá trị thật của biến, ở cả hai lần đo.
SET STATISTICS IO, TIME ON;
GO
DECLARE @r BIGINT, @t DATETIME2, @Tong DECIMAL(18,2), @SL DECIMAL(18,3), @Dem INT,
        @TuThang DATETIME2 = (SELECT TuNgayThang FROM #ThamSo), @DenThang DATETIME2 = (SELECT DenNgayThang FROM #ThamSo),
        @TuTuan DATETIME2 = (SELECT TuNgayTuan FROM #ThamSo),   @DenTuan DATETIME2 = (SELECT DenNgayTuan FROM #ThamSo),
        @TuLS DATETIME2 = (SELECT TuNgayLichSu FROM #ThamSo);

-- Q1. UC17: doanh thu một kho trong một tháng (lọc MaKho + khoảng NgayLap, chỉ tính hóa đơn bán hàng hợp lệ)
SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @Tong = SUM(TongTien), @Dem = COUNT(*)
FROM dbo.HoaDon
WHERE MaKho = N'KHO01'
  AND NgayLap >= @TuThang AND NgayLap < @DenThang
  AND TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
OPTION (RECOMPILE);
INSERT INTO #DoLuong SELECT 1, N'Q1 Doanh thu KHO01 trong 1 tháng', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME()), @Dem
FROM sys.dm_exec_requests WHERE session_id = @@SPID;

-- Q2. UC17: tổng số lượng đã bán của một sản phẩm (chỉ tính hóa đơn bán hàng hợp lệ)
SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @SL = SUM(ct.SoLuong), @Dem = COUNT(*)
FROM dbo.ChiTietHoaDon ct
JOIN dbo.HoaDon h ON h.MaHoaDon = ct.MaHoaDon
WHERE ct.MaSP = N'SP005'
  AND h.TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
OPTION (RECOMPILE);
INSERT INTO #DoLuong SELECT 2, N'Q2 Số lượng bán của SP005', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME()), @Dem
FROM sys.dm_exec_requests WHERE session_id = @@SPID;

-- Q3. UC14: lịch sử biến động 3 tháng của một sản phẩm tại một kho
SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @Dem = COUNT(*), @SL = MAX(SoDuSau)
FROM dbo.GiaoDichTonKho WHERE MaSP = N'SP002' AND MaKho = N'KHO01' AND NgayGiaoDich >= @TuLS OPTION (RECOMPILE);
INSERT INTO #DoLuong SELECT 3, N'Q3 Lịch sử tồn SP002 tại KHO01 (3 tháng)', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME()), @Dem
FROM sys.dm_exec_requests WHERE session_id = @@SPID;

-- Q4. UC17: doanh thu toàn hệ thống trong một tuần theo ngày thanh toán (chỉ tính hóa đơn bán hàng hợp lệ)
SELECT @r = logical_reads, @t = SYSDATETIME() FROM sys.dm_exec_requests WHERE session_id = @@SPID;
SELECT @Tong = SUM(TongTien), @Dem = COUNT(*)
FROM dbo.HoaDon
WHERE NgayThanhToan >= @TuTuan AND NgayThanhToan < @DenTuan
  AND TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA')
OPTION (RECOMPILE);
INSERT INTO #DoLuong SELECT 4, N'Q4 Doanh thu toàn hệ thống 1 tuần', logical_reads - @r, DATEDIFF(MILLISECOND, @t, SYSDATETIME()), @Dem
FROM sys.dm_exec_requests WHERE session_id = @@SPID;
GO
SET STATISTICS IO, TIME OFF;
GO

-- ---------------------------------------------------------------- Lưu và in kết quả
IF OBJECT_ID(N'tempdb.dbo.DT02_KetQuaDoHieuNang') IS NULL
    CREATE TABLE tempdb.dbo.DT02_KetQuaDoHieuNang (GiaiDoan NVARCHAR(10), STT INT, TruyVan NVARCHAR(120),
        SoTrangDoc BIGINT, ThoiGianMs INT, SoDong INT, ThoiDiem DATETIME2 DEFAULT SYSDATETIME());
DELETE FROM tempdb.dbo.DT02_KetQuaDoHieuNang WHERE GiaiDoan = N'TRUOC';
INSERT INTO tempdb.dbo.DT02_KetQuaDoHieuNang (GiaiDoan, STT, TruyVan, SoTrangDoc, ThoiGianMs, SoDong)
SELECT N'TRUOC', STT, TruyVan, SoTrangDoc, ThoiGianMs, SoDong FROM #DoLuong;
SELECT N'TRƯỚC tối ưu' AS GiaiDoan, TruyVan, SoTrangDoc, ThoiGianMs, SoDong FROM #DoLuong ORDER BY STT;
GO
