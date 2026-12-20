-- ============================================================================
-- database/performance/after_optimization.sql  |  DT02 - Công cụ benchmark SAU tối ưu  |  Lê Trung Phúc
--
-- LƯU Ý QUAN TRỌNG:
--   * File này CHỈ LÀ CÔNG CỤ BENCHMARK (đo hiệu năng trước/sau trên CSDL phát triển/thử nghiệm),
--     KHÔNG dùng như migration triển khai chính thức (không đưa vào Flyway migrations/ và không chạy trên production).
--   * Các chỉ mục triển khai chính thức phải được quản lý trong migration riêng của nhóm (vd. V2__indexes.sql / V4__indexes.sql).
--
--   sqlcmd -S localhost -E -C -I -f 65001 -b -d DT02 -i database\performance\after_optimization.sql
-- Chạy sau before_optimization.sql. File tạo lại tập chỉ mục benchmark (nếu chưa có), đo lại đúng 4 truy vấn,
-- cùng dữ liệu, cùng tham số, cùng SET STATISTICS IO/TIME, rồi in bảng so sánh SoTrangDoc (logical reads) trước/sau.
-- Chạy lại nhiều lần vẫn an toàn (chỉ tạo chỉ mục nếu chưa có).
-- Sau tối ưu kỳ vọng thấy Index SEEK trên chỉ mục mới thay cho Clustered Index Scan.
-- Quy ước hóa đơn bán hàng hợp lệ: TrangThai IN (N'HOAN_TAT', N'DA_DOI_TRA') (loại trừ NHAP, DA_HUY, CHO_DUYET_DOI_TRA).
-- ============================================================================
SET NOCOUNT ON;
GO

-- ---------------------------------------------------------------- Tạo chỉ mục
-- 1. Q1, UC17, vw_DoanhThuNgay: doanh thu theo kho và khoảng ngày lập (covering, không phải đọc lại bảng gốc).
IF INDEXPROPERTY(OBJECT_ID(N'dbo.HoaDon'), N'IX_HoaDon_Kho_NgayLap', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_HoaDon_Kho_NgayLap ON dbo.HoaDon (MaKho, NgayLap) INCLUDE (TongTien, TrangThai);
-- 2. Q4: doanh thu toàn hệ thống theo ngày thanh toán.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.HoaDon'), N'IX_HoaDon_NgayThanhToan', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_HoaDon_NgayThanhToan ON dbo.HoaDon (NgayThanhToan) INCLUDE (MaKho, NguoiLap, TongTien, TrangThai);
-- 3. Q2, UC17: tổng bán theo sản phẩm. Khóa chính (MaHoaDon, MaSP) không giúp lọc theo MaSP.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.ChiTietHoaDon'), N'IX_ChiTietHoaDon_MaSP', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_ChiTietHoaDon_MaSP ON dbo.ChiTietHoaDon (MaSP) INCLUDE (SoLuong, DonGiaBan);
-- 4. Q3, UC14, vw_LichSuNhapXuat, vw_NhapXuatTon_Thang, vw_HangChamLuanChuyen, vw_KiemTraNhatQuanTon.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.GiaoDichTonKho'), N'IX_GiaoDichTonKho_SP_Kho_Ngay', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_GiaoDichTonKho_SP_Kho_Ngay ON dbo.GiaoDichTonKho (MaSP, MaKho, NgayGiaoDich) INCLUDE (LoaiGiaoDich, SoLuongThayDoi, SoDuSau);
-- 5. vw_TonKhoChiTiet, vw_CanhBaoSapHet lọc theo kho (khóa chính bắt đầu bằng MaSP).
IF INDEXPROPERTY(OBJECT_ID(N'dbo.TonKho'), N'IX_TonKho_MaKho', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_TonKho_MaKho ON dbo.TonKho (MaKho) INCLUDE (SoLuongTon);
-- 6. vw_PhieuChoDuyet: phiếu nhập chờ duyệt theo kho.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.PhieuNhap'), N'IX_PhieuNhap_Kho_TrangThai', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_PhieuNhap_Kho_TrangThai ON dbo.PhieuNhap (MaKho, TrangThai) INCLUDE (NgayLap, NguoiLap);
-- 7. fn_KhoDuocXem, fn_LaQuanLyKho: tra phân công theo kho.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.PhanCongKho'), N'IX_PhanCongKho_MaKho', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_PhanCongKho_MaKho ON dbo.PhanCongKho (MaKho) INCLUDE (LoaiPhanCong);
-- 8. Khóa ngoại Kho -> ChiNhanh (SQL Server không tự tạo chỉ mục cho khóa ngoại); fn_KhoDuocXem của QL chi nhánh.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.Kho'), N'IX_Kho_MaChiNhanh', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_Kho_MaChiNhanh ON dbo.Kho (MaChiNhanh);
-- 9. vw_NhatKyKiemToan: màn hình nhật ký lọc theo bảng và thời gian.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.NhatKyKiemToan'), N'IX_NhatKy_TenBang_ThoiGian', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_NhatKy_TenBang_ThoiGian ON dbo.NhatKyKiemToan (TenBang, ThoiGian);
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
DELETE FROM tempdb.dbo.DT02_KetQuaDoHieuNang WHERE GiaiDoan = N'SAU';
INSERT INTO tempdb.dbo.DT02_KetQuaDoHieuNang (GiaiDoan, STT, TruyVan, SoTrangDoc, ThoiGianMs, SoDong)
SELECT N'SAU', STT, TruyVan, SoTrangDoc, ThoiGianMs, SoDong FROM #DoLuong;
SELECT N'SAU tối ưu' AS GiaiDoan, TruyVan, SoTrangDoc, ThoiGianMs, SoDong FROM #DoLuong ORDER BY STT;
GO

-- ---------------------------------------------------------------- So sánh trước / sau (cùng truy vấn, cùng tham số)
SELECT s.TruyVan, t.SoDong AS SoDong_Truoc, s.SoDong AS SoDong_Sau,
       t.SoTrangDoc AS TrangDoc_Truoc, s.SoTrangDoc AS TrangDoc_Sau,
       CAST(100.0 * (t.SoTrangDoc - s.SoTrangDoc) / NULLIF(t.SoTrangDoc, 0) AS DECIMAL(5,1)) AS PhanTramGiam,
       t.ThoiGianMs AS Ms_Truoc, s.ThoiGianMs AS Ms_Sau,
       CASE WHEN t.SoDong = s.SoDong THEN N'cùng kết quả' ELSE N'KHÁC KẾT QUẢ: dữ liệu đã đổi giữa 2 lần đo' END AS KiemTra
FROM tempdb.dbo.DT02_KetQuaDoHieuNang s
LEFT JOIN tempdb.dbo.DT02_KetQuaDoHieuNang t ON t.GiaiDoan = N'TRUOC' AND t.STT = s.STT
WHERE s.GiaiDoan = N'SAU'
ORDER BY s.STT;
GO

-- Danh sách chỉ mục tối ưu đang có (đưa vào báo cáo)
SELECT OBJECT_NAME(i.object_id) AS Bang, i.name AS ChiMuc, i.type_desc
FROM sys.indexes i
WHERE i.name LIKE N'IX[_]%' AND OBJECTPROPERTY(i.object_id, N'IsUserTable') = 1
ORDER BY Bang, ChiMuc;
GO
