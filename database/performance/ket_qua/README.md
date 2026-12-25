# Kết quả đo hiệu năng trước và sau khi tạo chỉ mục

Đo ngày 24/12/2026 bằng `before_optimization.sql` rồi `after_optimization.sql`, trên database thử nghiệm dựng từ V1–V4
(35.000 hóa đơn, 105.000 dòng chi tiết hóa đơn, 105.123 dòng `GiaoDichTonKho`), đã chạy trước một lượt để dữ liệu nằm sẵn trong bộ nhớ.

Máy đo dùng **SQL Server 2025** (compatibility level 170), không phải SQL Server 2022 như môi trường của nhóm.
Đo lại trên SQL Server 2022 thì số trang đọc và hình dạng plan có thể khác đôi chút.

## Số trang đọc (logical reads) từ `SET STATISTICS IO`

| Truy vấn | Trước | Sau | Giảm | Truy cập bảng trước → sau | Số dòng khớp điều kiện |
|---|---:|---:|---:|---|---:|
| Q1. Doanh thu KHO01 trong 1 tháng | 482 | 9 | 98,1% | Clustered Index Scan → Index Seek `IX_HoaDon_Kho_NgayLap` | 720 |
| Q2. Số lượng bán của SP005 | 1.587 (1.105 + 482) | 285 (34 + 251) | 82,0% | `ChiTietHoaDon`: Clustered Index Scan → Index Seek `IX_ChiTietHoaDon_MaSP`; `HoaDon`: Clustered Index Scan → Index Scan | 5.557 |
| Q3. Lịch sử tồn SP002 tại KHO01, 3 tháng | 1.429 | 12 | 99,2% | Clustered Index Scan → Index Seek `IX_GiaoDichTonKho_SP_Kho_Ngay` | 729 |
| Q4. Doanh thu toàn hệ thống 1 tuần | 482 | 11 | 97,7% | Clustered Index Scan → Index Seek `IX_HoaDon_NgayThanhToan` | 1.008 |

Số dòng kết quả trước và sau bằng nhau ở cả 4 câu.

## Thời gian từ `SET STATISTICS TIME` (một lần đo)

| Truy vấn | CPU trước | CPU sau | Elapsed trước | Elapsed sau |
|---|---:|---:|---:|---:|
| Q1 | 0 ms | 0 ms | 8 ms | 1 ms |
| Q2 | 47 ms | 32 ms | 41 ms | 28 ms |
| Q3 | 15 ms | 0 ms | 16 ms | 0 ms |
| Q4 | 16 ms | 0 ms | 8 ms | 1 ms |

## Nhận xét

- Nên lấy **số trang đọc** làm căn cứ kết luận. Thời gian chỉ vài ms đến vài chục ms, đo một lần nên dao động nhiều.
- Trước tối ưu, cả 4 câu đều quét toàn bộ bảng. Sau tối ưu, Q1, Q3 và Q4 chỉ đọc đúng những dòng cần.
- Q2 giảm ít hơn vì SP005 có tới 5.557 dòng bán: SQL Server vẫn quét `HoaDon` để lọc trạng thái, nhưng quét trên chỉ mục nhỏ hơn (251 trang thay vì 482).
- Bảng so sánh cuối `sau_toi_uu_statistics.txt` có số trang cao hơn bảng trên (vd. Q1: 511 → 46) vì cột `SoTrangDoc` lấy từ
  `sys.dm_exec_requests`, tính cả phần biên dịch và ghi bảng tạm. Báo cáo nên dùng số `STATISTICS IO` ở bảng trên.

## Các file

| File | Nội dung |
|---|---|
| `truoc_toi_uu_statistics.txt`, `sau_toi_uu_statistics.txt` | Kết quả gốc của `SET STATISTICS IO, TIME ON` |
| `Q1_before.sqlplan` … `Q4_after.sqlplan` | Actual Execution Plan gốc; mở bằng SSMS để xem hoặc chụp màn hình |
| `Q1_truoc_sau.png` … `Q4_truoc_sau.png` | Ảnh plan trước và sau, **vẽ lại** từ file `.sqlplan` (không phải ảnh chụp SSMS). Viền đỏ là quét bảng hoặc chỉ mục, viền xanh là Index Seek |

Plan được lấy ở lượt chạy riêng với `SET STATISTICS XML ON`, cùng truy vấn, tham số và dữ liệu với lượt đo IO/TIME.
