SET NOCOUNT ON;
GO

-- 1.Q1, UC17: Doanh thu theo kho và khoảng ngày lập (covering index).
IF INDEXPROPERTY(OBJECT_ID(N'dbo.HoaDon'), N'IX_HoaDon_Kho_NgayLap', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_HoaDon_Kho_NgayLap
        ON dbo.HoaDon (MaKho, NgayLap)
        INCLUDE (TongTien, TrangThai);

-- 2.Q4, vw_DoanhThuNgay: Doanh thu toàn hệ thống theo ngày thanh toán.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.HoaDon'), N'IX_HoaDon_NgayThanhToan', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_HoaDon_NgayThanhToan
        ON dbo.HoaDon (NgayThanhToan)
        INCLUDE (MaKho, NguoiLap, TongTien, TrangThai);

-- 3.Q2, UC17: Sản phẩm bán chạy / tổng bán theo mã sản phẩm.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.ChiTietHoaDon'), N'IX_ChiTietHoaDon_MaSP', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_ChiTietHoaDon_MaSP
        ON dbo.ChiTietHoaDon (MaSP)
        INCLUDE (SoLuong, DonGiaGoc, TyLeChietKhau, DonGiaBan);

-- 4.Q3, UC14: Lịch sử biến động theo sản phẩm, kho, thời gian (hỗ trợ các view kiểm tra nhất quán & hàng chậm luân chuyển).
IF INDEXPROPERTY(OBJECT_ID(N'dbo.GiaoDichTonKho'), N'IX_GiaoDichTonKho_SP_Kho_Ngay', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_GiaoDichTonKho_SP_Kho_Ngay
        ON dbo.GiaoDichTonKho (MaSP, MaKho, NgayGiaoDich)
        INCLUDE (LoaiGiaoDich, SoLuongThayDoi, SoDuSau);

-- 5.UC14, UC17: Tồn kho theo kho (khóa chính bắt đầu bằng MaSP nên lọc theo MaKho cần chỉ mục này).
IF INDEXPROPERTY(OBJECT_ID(N'dbo.TonKho'), N'IX_TonKho_MaKho', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_TonKho_MaKho
        ON dbo.TonKho (MaKho)
        INCLUDE (SoLuongTon);

-- 6.UC10: Danh sách phiếu nhập chờ duyệt theo kho.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.PhieuNhap'), N'IX_PhieuNhap_Kho_TrangThai', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_PhieuNhap_Kho_TrangThai
        ON dbo.PhieuNhap (MaKho, TrangThai)
        INCLUDE (NgayLap, NguoiLap);

-- 7.BR09: Hỗ trợ fn_KhoDuocXem, fn_LaQuanLyKho tra phân công theo kho.
IF INDEXPROPERTY(OBJECT_ID(N'dbo.PhanCongKho'), N'IX_PhanCongKho_MaKho', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_PhanCongKho_MaKho
        ON dbo.PhanCongKho (MaKho)
        INCLUDE (LoaiPhanCong);

-- 8.Khóa ngoại Kho -> ChiNhanh (SQL Server không tự tạo chỉ mục cho khóa ngoại)
IF INDEXPROPERTY(OBJECT_ID(N'dbo.Kho'), N'IX_Kho_MaChiNhanh', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_Kho_MaChiNhanh
        ON dbo.Kho (MaChiNhanh);

-- 9.UC06: Màn hình nhật ký kiểm toán lọc theo tên bảng và thời gian
IF INDEXPROPERTY(OBJECT_ID(N'dbo.NhatKyKiemToan'), N'IX_NhatKy_TenBang_ThoiGian', N'IndexID') IS NULL
    CREATE NONCLUSTERED INDEX IX_NhatKy_TenBang_ThoiGian
        ON dbo.NhatKyKiemToan (TenBang, ThoiGian);
GO
