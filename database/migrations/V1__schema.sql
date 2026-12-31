SET NOCOUNT ON;
GO

-- 1. tổ chức và nhân sự
CREATE TABLE dbo.ChiNhanh (
    MaChiNhanh   NVARCHAR(10)  NOT NULL,
    TenChiNhanh  NVARCHAR(150) NOT NULL,
    DiaChi       NVARCHAR(255) NULL,
    TrangThai    BIT           NOT NULL CONSTRAINT DF_ChiNhanh_TrangThai DEFAULT (1),   
    CONSTRAINT PK_ChiNhanh PRIMARY KEY (MaChiNhanh)                                       
);
GO

CREATE TABLE dbo.Kho (
    MaKho       NVARCHAR(10)  NOT NULL,
    TenKho      NVARCHAR(150) NOT NULL,
    MaChiNhanh  NVARCHAR(10)  NOT NULL,                                                   
    TrangThai   BIT           NOT NULL CONSTRAINT DF_Kho_TrangThai DEFAULT (1),
    CONSTRAINT PK_Kho PRIMARY KEY (MaKho),
    CONSTRAINT FK_Kho_ChiNhanh FOREIGN KEY (MaChiNhanh) REFERENCES dbo.ChiNhanh (MaChiNhanh)  
        ON DELETE NO ACTION 
);
GO

CREATE TABLE dbo.VaiTro (
    MaVaiTro   NVARCHAR(30)  NOT NULL,       
    TenVaiTro  NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_VaiTro PRIMARY KEY (MaVaiTro),
    CONSTRAINT UQ_VaiTro_Ten UNIQUE (TenVaiTro)
);
GO


CREATE TABLE dbo.NhanVien (
    MaNV        INT           IDENTITY(1,1) NOT NULL,
    HoTen       NVARCHAR(150) NOT NULL,
    GioiTinh    NVARCHAR(10)  NULL,
    MaVaiTro    NVARCHAR(30)  NOT NULL,
    MaChiNhanh  NVARCHAR(10)  NULL,         
    TrangThai   BIT           NOT NULL CONSTRAINT DF_NhanVien_TrangThai DEFAULT (1),
    CONSTRAINT PK_NhanVien PRIMARY KEY (MaNV),
    CONSTRAINT CK_NhanVien_GioiTinh CHECK (GioiTinh IS NULL OR GioiTinh IN (N'NAM', N'NU', N'KHAC')),
    CONSTRAINT CK_NhanVien_PhamVi CHECK ( (MaVaiTro = N'QUAN_TRI'  AND MaChiNhanh IS NULL) OR (MaVaiTro <> N'QUAN_TRI' AND MaChiNhanh IS NOT NULL) ),
    CONSTRAINT FK_NhanVien_VaiTro FOREIGN KEY (MaVaiTro) REFERENCES dbo.VaiTro (MaVaiTro),
    CONSTRAINT FK_NhanVien_ChiNhanh FOREIGN KEY (MaChiNhanh) REFERENCES dbo.ChiNhanh (MaChiNhanh)
);
GO


CREATE TABLE dbo.TaiKhoan (
    MaTaiKhoan   INT           IDENTITY(1,1) NOT NULL,
    MaNV         INT           NOT NULL,
    TenDangNhap  NVARCHAR(50)  NOT NULL,
    MatKhauBam   NVARCHAR(255) NOT NULL,     
    TrangThai    BIT           NOT NULL CONSTRAINT DF_TaiKhoan_TrangThai DEFAULT (1),
    CONSTRAINT PK_TaiKhoan PRIMARY KEY (MaTaiKhoan),
    CONSTRAINT UQ_TaiKhoan_MaNV UNIQUE (MaNV),                                           
    CONSTRAINT UQ_TaiKhoan_TenDangNhap UNIQUE (TenDangNhap),                             
    CONSTRAINT CK_TaiKhoan_MatKhauBam CHECK (LEN(MatKhauBam) >= 40),                     
    CONSTRAINT FK_TaiKhoan_NhanVien FOREIGN KEY (MaNV) REFERENCES dbo.NhanVien (MaNV)
);
GO


CREATE TABLE dbo.PhanCongKho (
    MaNV          INT          NOT NULL,
    MaKho         NVARCHAR(10) NOT NULL,
    LoaiPhanCong  NVARCHAR(20) NOT NULL,        
    NgayPhanCong  DATETIME2(0) NOT NULL CONSTRAINT DF_PhanCongKho_Ngay DEFAULT (SYSDATETIME()),
    CONSTRAINT CK_PhanCongKho_Loai CHECK (LoaiPhanCong IN (N'QUAN_LY', N'NHAN_VIEN')),
    CONSTRAINT PK_PhanCongKho PRIMARY KEY (MaNV, MaKho),
    CONSTRAINT FK_PhanCongKho_NhanVien FOREIGN KEY (MaNV) REFERENCES dbo.NhanVien (MaNV),
    CONSTRAINT FK_PhanCongKho_Kho FOREIGN KEY (MaKho) REFERENCES dbo.Kho (MaKho)
);
GO

CREATE UNIQUE NONCLUSTERED INDEX UQ_PhanCongKho_QuanLy_MoiKho
    ON dbo.PhanCongKho (MaKho)
    WHERE LoaiPhanCong = N'QUAN_LY';
GO

-- 2. Sản phẩm, Đối tác và Giá bán
CREATE TABLE dbo.DonViTinh (                   
    MaDVT   NVARCHAR(10) NOT NULL,
    TenDVT  NVARCHAR(50) NOT NULL,
    CONSTRAINT PK_DonViTinh PRIMARY KEY (MaDVT),
    CONSTRAINT UQ_DonViTinh_Ten UNIQUE (TenDVT)
);
GO

CREATE TABLE dbo.DanhMucSanPham (              
    MaDanhMuc     INT           IDENTITY(1,1) NOT NULL,
    TenDanhMuc    NVARCHAR(150) NOT NULL,
    MaDanhMucCha  INT           NULL,            
    CONSTRAINT PK_DanhMucSanPham PRIMARY KEY (MaDanhMuc),
    CONSTRAINT CK_DanhMuc_KhongTuCha CHECK (MaDanhMucCha IS NULL OR MaDanhMucCha <> MaDanhMuc),
    CONSTRAINT FK_DanhMuc_Cha FOREIGN KEY (MaDanhMucCha) REFERENCES dbo.DanhMucSanPham (MaDanhMuc)
);
GO

CREATE TABLE dbo.SanPham (
    MaSP        NVARCHAR(30)  NOT NULL,          
    TenSP       NVARCHAR(200) NOT NULL,
    MaDanhMuc   INT           NOT NULL,
    MaDVT       NVARCHAR(10)  NOT NULL,
    TrangThai   BIT           NOT NULL CONSTRAINT DF_SanPham_TrangThai DEFAULT (1),
    CONSTRAINT PK_SanPham PRIMARY KEY (MaSP),
    CONSTRAINT FK_SanPham_DanhMuc FOREIGN KEY (MaDanhMuc) REFERENCES dbo.DanhMucSanPham (MaDanhMuc),
    CONSTRAINT FK_SanPham_DVT FOREIGN KEY (MaDVT) REFERENCES dbo.DonViTinh (MaDVT)
);
GO

CREATE TABLE dbo.NhaCungCap (
    MaNCC       NVARCHAR(10)  NOT NULL,
    TenNCC      NVARCHAR(200) NOT NULL,
    SoDienThoai NVARCHAR(20)  NULL,
    DiaChi      NVARCHAR(255) NULL,
    TrangThai   BIT           NOT NULL CONSTRAINT DF_NCC_TrangThai DEFAULT (1),
    CONSTRAINT PK_NhaCungCap PRIMARY KEY (MaNCC)
);
GO

CREATE TABLE dbo.KhachHang (
    MaKH        INT           IDENTITY(1,1) NOT NULL,
    LoaiDonVi   NVARCHAR(30)  NOT NULL CONSTRAINT DF_KhachHang_LoaiDonVi DEFAULT (N'DAI_LY'),
    TenDoiTac   NVARCHAR(200) NOT NULL, -- VD: CellphoneS Cầu Giấy, Điện Máy Xanh, Siêu thị WinMart...
    NguoiLienHe NVARCHAR(150) NULL,     -- Người đại diện nhập hàng của đối tác
    SoDienThoai NVARCHAR(20)  NULL,
    Email       NVARCHAR(150) NULL,
    DiaChi      NVARCHAR(255) NULL,
    NgayTao     DATETIME2(0)  NOT NULL CONSTRAINT DF_KhachHang_Ngay DEFAULT (SYSDATETIME()),
    TrangThai   BIT           NOT NULL CONSTRAINT DF_KhachHang_TrangThai DEFAULT (1),
    CONSTRAINT PK_KhachHang PRIMARY KEY (MaKH),
    CONSTRAINT CK_KhachHang_LoaiDonVi CHECK (LoaiDonVi IN (
        N'CHUOI_BAN_LE',  -- Chuỗi cửa hàng: CellphoneS, Điện Máy Xanh, FPT Shop...
        N'SIEU_THI',      -- Siêu thị: WinMart, Co.opmart, GO!...
        N'TTTM',          -- Trung tâm thương mại: AEON Mall, Lotte...
        N'DAI_LY',        -- Đại lý cấp 1/2, cửa hàng địa phương
        N'KHO_NHO',       -- Kho sỉ nhỏ / kho vệ tinh
        N'DOANH_NGHIEP'   -- Công ty / dự án mua lô thiết bị
    ))
);
GO

-- temporal table lưu lịch sử thay đổi giá bán vào dbo.GiaBanLichSu
CREATE TABLE dbo.GiaBan (
    MaSP          NVARCHAR(30)  NOT NULL,
    GiaBan        DECIMAL(18,2) NOT NULL,
    NguoiCapNhat  INT           NOT NULL,         
    SysStartTime  DATETIME2(0) GENERATED ALWAYS AS ROW START HIDDEN NOT NULL,
    SysEndTime    DATETIME2(0) GENERATED ALWAYS AS ROW END   HIDDEN NOT NULL,
    PERIOD FOR SYSTEM_TIME (SysStartTime, SysEndTime),
    CONSTRAINT PK_GiaBan PRIMARY KEY (MaSP),
    CONSTRAINT CK_GiaBan_DuongSo CHECK (GiaBan > 0),                                       
    CONSTRAINT FK_GiaBan_SanPham FOREIGN KEY (MaSP) REFERENCES dbo.SanPham (MaSP),
    CONSTRAINT FK_GiaBan_NguoiCapNhat FOREIGN KEY (NguoiCapNhat) REFERENCES dbo.NhanVien (MaNV)
)
WITH (SYSTEM_VERSIONING = ON (HISTORY_TABLE = dbo.GiaBanLichSu));
GO

-- 3. tồn kho và biến động
CREATE TABLE dbo.TonKho (
    MaSP         NVARCHAR(30)  NOT NULL,
    MaKho        NVARCHAR(10)  NOT NULL,
    SoLuongTon   DECIMAL(18,3) NOT NULL CONSTRAINT DF_TonKho_SL DEFAULT (0),
    NgayCapNhat  DATETIME2(0)  NOT NULL CONSTRAINT DF_TonKho_Ngay DEFAULT (SYSDATETIME()),
    RowVer       ROWVERSION    NOT NULL,          
    CONSTRAINT PK_TonKho PRIMARY KEY (MaSP, MaKho),                                        
    CONSTRAINT CK_TonKho_KhongAm CHECK (SoLuongTon >= 0),                                  
    CONSTRAINT FK_TonKho_SanPham FOREIGN KEY (MaSP) REFERENCES dbo.SanPham (MaSP),
    CONSTRAINT FK_TonKho_Kho FOREIGN KEY (MaKho) REFERENCES dbo.Kho (MaKho)
);
GO


CREATE TABLE dbo.GiaoDichTonKho (
    MaGiaoDich       BIGINT        IDENTITY(1,1) NOT NULL,
    NgayGiaoDich     DATETIME2(3)  NOT NULL CONSTRAINT DF_GDTK_Ngay DEFAULT (SYSDATETIME()),
    MaSP             NVARCHAR(30)  NOT NULL,
    MaKho            NVARCHAR(10)  NOT NULL,
    LoaiGiaoDich     NVARCHAR(20)  NOT NULL,      
    SoLuongThayDoi   DECIMAL(18,3) NOT NULL,      
    SoDuSau          DECIMAL(18,3) NOT NULL,      
    MaChungTu        NVARCHAR(30)  NULL,          
    NguoiThucHien    INT           NULL,
    CONSTRAINT PK_GiaoDichTonKho PRIMARY KEY (MaGiaoDich),
    CONSTRAINT CK_GDTK_Loai CHECK (LoaiGiaoDich IN (N'NHAP', N'XUAT_KHAC', N'DIEU_CHUYEN_RA',
                                                    N'DIEU_CHUYEN_VAO', N'KIEM_KE', N'BAN_HANG', N'HOAN_DOI_TRA')),
    CONSTRAINT CK_GDTK_KhacKhong CHECK (SoLuongThayDoi <> 0),
    CONSTRAINT CK_GDTK_ChieuBienDong CHECK (
    (LoaiGiaoDich IN (N'NHAP', N'DIEU_CHUYEN_VAO', N'HOAN_DOI_TRA') AND SoLuongThayDoi > 0)
 OR (LoaiGiaoDich IN (N'XUAT_KHAC', N'DIEU_CHUYEN_RA', N'BAN_HANG')  AND SoLuongThayDoi < 0)
 OR (LoaiGiaoDich = N'KIEM_KE')
),
    CONSTRAINT CK_GDTK_SoDuKhongAm CHECK (SoDuSau >= 0),                                 
    CONSTRAINT FK_GDTK_SanPham FOREIGN KEY (MaSP) REFERENCES dbo.SanPham (MaSP),
    CONSTRAINT FK_GDTK_Kho FOREIGN KEY (MaKho) REFERENCES dbo.Kho (MaKho),
    CONSTRAINT FK_GDTK_NhanVien FOREIGN KEY (NguoiThucHien) REFERENCES dbo.NhanVien (MaNV)
);
GO
-- 4. Nhập kho
CREATE TABLE dbo.PhieuNhap (
    MaPhieuNhap  INT           IDENTITY(1,1) NOT NULL,
    SoChungTu    NVARCHAR(30)  NOT NULL,
    MaKho        NVARCHAR(10)  NOT NULL,
    MaNCC        NVARCHAR(10)  NOT NULL,
    NguoiLap     INT           NOT NULL,
    NguoiDuyet   INT           NULL,
    TrangThai    NVARCHAR(20)  NOT NULL CONSTRAINT DF_PhieuNhap_TT DEFAULT (N'NHAP'),
    NgayLap      DATETIME2(0)  NOT NULL CONSTRAINT DF_PhieuNhap_NgayLap DEFAULT (SYSDATETIME()),
    NgayDuyet    DATETIME2(0)  NULL,
    CONSTRAINT PK_PhieuNhap PRIMARY KEY (MaPhieuNhap),
    CONSTRAINT UQ_PhieuNhap_SoChungTu UNIQUE (SoChungTu),                                  
    CONSTRAINT CK_PhieuNhap_TrangThai CHECK (TrangThai IN (N'NHAP', N'CHO_DUYET', N'HOAN_TAT', N'TU_CHOI', N'HUY')),
    CONSTRAINT CK_PhieuNhap_PhanTach CHECK (NguoiDuyet IS NULL OR NguoiDuyet <> NguoiLap), 
    CONSTRAINT CK_PhieuNhap_DaDuyet CHECK (TrangThai <> N'HOAN_TAT' OR NguoiDuyet IS NOT NULL),
    CONSTRAINT FK_PhieuNhap_Kho FOREIGN KEY (MaKho) REFERENCES dbo.Kho (MaKho),
    CONSTRAINT FK_PhieuNhap_NCC FOREIGN KEY (MaNCC) REFERENCES dbo.NhaCungCap (MaNCC),
    CONSTRAINT FK_PhieuNhap_NguoiLap FOREIGN KEY (NguoiLap) REFERENCES dbo.NhanVien (MaNV),
    CONSTRAINT FK_PhieuNhap_NguoiDuyet FOREIGN KEY (NguoiDuyet) REFERENCES dbo.NhanVien (MaNV)
);
GO

CREATE TABLE dbo.ChiTietPhieuNhap (           
    MaPhieuNhap  INT           NOT NULL,
    MaSP         NVARCHAR(30)  NOT NULL,
    SoLuong      DECIMAL(18,3) NOT NULL,
    DonGiaNhap   DECIMAL(18,2) NOT NULL,
    CONSTRAINT PK_ChiTietPhieuNhap PRIMARY KEY (MaPhieuNhap, MaSP),
    CONSTRAINT CK_CTPN_SoLuong CHECK (SoLuong > 0),                                        
    CONSTRAINT CK_CTPN_DonGia CHECK (DonGiaNhap > 0),                                      
    CONSTRAINT FK_CTPN_Phieu FOREIGN KEY (MaPhieuNhap) REFERENCES dbo.PhieuNhap (MaPhieuNhap),
    CONSTRAINT FK_CTPN_SanPham FOREIGN KEY (MaSP) REFERENCES dbo.SanPham (MaSP)
);
GO

-- 5. Xuất kho khác
CREATE TABLE dbo.PhieuXuat (
    MaPhieuXuat  INT           IDENTITY(1,1) NOT NULL,
    SoChungTu    NVARCHAR(30)  NOT NULL,
    MaKho        NVARCHAR(10)  NOT NULL,
    LoaiXuat     NVARCHAR(20)  NOT NULL,          
    MaNCC        NVARCHAR(10)  NULL,               
    NguoiLap     INT           NOT NULL,
    NguoiDuyet   INT           NULL,
    TrangThai    NVARCHAR(20)  NOT NULL CONSTRAINT DF_PhieuXuat_TT DEFAULT (N'NHAP'),
    NgayLap      DATETIME2(0)  NOT NULL CONSTRAINT DF_PhieuXuat_NgayLap DEFAULT (SYSDATETIME()),
    NgayDuyet    DATETIME2(0)  NULL,
    CONSTRAINT PK_PhieuXuat PRIMARY KEY (MaPhieuXuat),
    CONSTRAINT UQ_PhieuXuat_SoChungTu UNIQUE (SoChungTu),
    CONSTRAINT CK_PhieuXuat_LoaiXuat CHECK (LoaiXuat IN (N'HUY_HONG', N'HAO_HUT', N'TRA_NCC')),
    CONSTRAINT CK_PhieuXuat_TrangThai CHECK (TrangThai IN (N'NHAP', N'CHO_DUYET', N'HOAN_TAT', N'TU_CHOI', N'HUY')),
    CONSTRAINT CK_PhieuXuat_PhanTach CHECK (NguoiDuyet IS NULL OR NguoiDuyet <> NguoiLap), 
    CONSTRAINT CK_PhieuXuat_DaDuyet CHECK (TrangThai <> N'HOAN_TAT' OR NguoiDuyet IS NOT NULL),
    CONSTRAINT CK_PhieuXuat_NCC CHECK ((LoaiXuat = N'TRA_NCC' AND MaNCC IS NOT NULL) OR (LoaiXuat <> N'TRA_NCC' AND MaNCC IS NULL)),
    CONSTRAINT FK_PhieuXuat_Kho FOREIGN KEY (MaKho) REFERENCES dbo.Kho (MaKho),
    CONSTRAINT FK_PhieuXuat_NCC FOREIGN KEY (MaNCC) REFERENCES dbo.NhaCungCap (MaNCC),
    CONSTRAINT FK_PhieuXuat_NguoiLap FOREIGN KEY (NguoiLap) REFERENCES dbo.NhanVien (MaNV),
    CONSTRAINT FK_PhieuXuat_NguoiDuyet FOREIGN KEY (NguoiDuyet) REFERENCES dbo.NhanVien (MaNV)
);
GO

CREATE TABLE dbo.ChiTietPhieuXuat (
    MaPhieuXuat  INT           NOT NULL,
    MaSP         NVARCHAR(30)  NOT NULL,
    SoLuong      DECIMAL(18,3) NOT NULL,
    CONSTRAINT PK_ChiTietPhieuXuat PRIMARY KEY (MaPhieuXuat, MaSP),
    CONSTRAINT CK_CTPX_SoLuong CHECK (SoLuong > 0),                                        
    CONSTRAINT FK_CTPX_Phieu FOREIGN KEY (MaPhieuXuat) REFERENCES dbo.PhieuXuat (MaPhieuXuat),
    CONSTRAINT FK_CTPX_SanPham FOREIGN KEY (MaSP) REFERENCES dbo.SanPham (MaSP)
);
GO

-- 6. Điều chuyển kho
CREATE TABLE dbo.PhieuDieuChuyen (
    MaPhieuDC     INT           IDENTITY(1,1) NOT NULL,
    SoChungTu     NVARCHAR(30)  NOT NULL,
    MaKhoXuat     NVARCHAR(10)  NOT NULL,
    MaKhoNhan     NVARCHAR(10)  NOT NULL,
    NguoiLap      INT           NOT NULL,
    NguoiDuyet    INT           NULL,
    NguoiXacNhan  INT           NULL,               
    TrangThai     NVARCHAR(20)  NOT NULL CONSTRAINT DF_PhieuDC_TT DEFAULT (N'NHAP'),
    NgayLap       DATETIME2(0)  NOT NULL CONSTRAINT DF_PhieuDC_NgayLap DEFAULT (SYSDATETIME()),
    NgayDuyet     DATETIME2(0)  NULL,
    NgayXuat      DATETIME2(0)  NULL,               
    NgayNhan      DATETIME2(0)  NULL,               
    CONSTRAINT PK_PhieuDieuChuyen PRIMARY KEY (MaPhieuDC),
    CONSTRAINT UQ_PhieuDC_SoChungTu UNIQUE (SoChungTu),
    CONSTRAINT CK_PhieuDC_KhacKho CHECK (MaKhoXuat <> MaKhoNhan),                          
    CONSTRAINT CK_PhieuDC_TrangThai CHECK (TrangThai IN (N'NHAP', N'CHO_DUYET', N'DA_DUYET',
                                                         N'DANG_VAN_CHUYEN', N'HOAN_TAT', N'TU_CHOI', N'HUY')),
    CONSTRAINT CK_PhieuDC_PhanTach CHECK (NguoiDuyet IS NULL OR NguoiDuyet <> NguoiLap), 
    CONSTRAINT CK_PhieuDC_NguoiDuyet CHECK (TrangThai NOT IN (N'DA_DUYET', N'DANG_VAN_CHUYEN', N'HOAN_TAT') OR NguoiDuyet IS NOT NULL),
    CONSTRAINT CK_PhieuDC_XacNhan    CHECK (TrangThai <> N'HOAN_TAT' OR NguoiXacNhan IS NOT NULL),
    CONSTRAINT FK_PhieuDC_KhoXuat FOREIGN KEY (MaKhoXuat) REFERENCES dbo.Kho (MaKho),
    CONSTRAINT FK_PhieuDC_KhoNhan FOREIGN KEY (MaKhoNhan) REFERENCES dbo.Kho (MaKho),
    CONSTRAINT FK_PhieuDC_NguoiLap FOREIGN KEY (NguoiLap) REFERENCES dbo.NhanVien (MaNV),
    CONSTRAINT FK_PhieuDC_NguoiDuyet FOREIGN KEY (NguoiDuyet) REFERENCES dbo.NhanVien (MaNV),
    CONSTRAINT FK_PhieuDC_NguoiXacNhan FOREIGN KEY (NguoiXacNhan) REFERENCES dbo.NhanVien (MaNV)
);
GO

CREATE TABLE dbo.ChiTietDieuChuyen (
    MaPhieuDC     INT           NOT NULL,
    MaSP          NVARCHAR(30)  NOT NULL,
    SoLuongXuat   DECIMAL(18,3) NOT NULL,
    SoLuongNhan   DECIMAL(18,3) NULL,              
    LyDoChenhLech NVARCHAR(255) NULL,
    ChenhLech     AS (SoLuongXuat - SoLuongNhan),   
    CONSTRAINT PK_ChiTietDieuChuyen PRIMARY KEY (MaPhieuDC, MaSP),
    CONSTRAINT CK_CTDC_SoLuongXuat CHECK (SoLuongXuat > 0),                               
    CONSTRAINT CK_CTDC_SoLuongNhan CHECK (SoLuongNhan IS NULL OR SoLuongNhan >= 0),
    CONSTRAINT CK_CTDC_KhongVuotXuat CHECK (SoLuongNhan IS NULL OR SoLuongNhan <= SoLuongXuat), 
    CONSTRAINT FK_CTDC_Phieu FOREIGN KEY (MaPhieuDC) REFERENCES dbo.PhieuDieuChuyen (MaPhieuDC),
    CONSTRAINT FK_CTDC_SanPham FOREIGN KEY (MaSP) REFERENCES dbo.SanPham (MaSP)
);
GO

-- 7. Kiểm kê kho
CREATE TABLE dbo.PhieuKiemKe (
    MaPhieuKK    INT           IDENTITY(1,1) NOT NULL,
    SoChungTu    NVARCHAR(30)  NOT NULL,
    MaKho        NVARCHAR(10)  NOT NULL,
    NguoiLap     INT           NOT NULL,
    NguoiDuyet   INT           NULL,
    TrangThai    NVARCHAR(20)  NOT NULL CONSTRAINT DF_PhieuKK_TT DEFAULT (N'DANG_KIEM_KE'),
    NgayLap      DATETIME2(0)  NOT NULL CONSTRAINT DF_PhieuKK_NgayLap DEFAULT (SYSDATETIME()),
    NgayDuyet    DATETIME2(0)  NULL,
    CONSTRAINT PK_PhieuKiemKe PRIMARY KEY (MaPhieuKK),
    CONSTRAINT UQ_PhieuKK_SoChungTu UNIQUE (SoChungTu),
    CONSTRAINT CK_PhieuKK_TrangThai CHECK (TrangThai IN (N'DANG_KIEM_KE', N'CHO_DUYET', N'HOAN_TAT', N'TU_CHOI')),
    CONSTRAINT CK_PhieuKK_PhanTach CHECK (NguoiDuyet IS NULL OR NguoiDuyet <> NguoiLap),  
    CONSTRAINT CK_PhieuKK_DaDuyet CHECK (TrangThai <> N'HOAN_TAT' OR NguoiDuyet IS NOT NULL),
    CONSTRAINT FK_PhieuKK_Kho FOREIGN KEY (MaKho) REFERENCES dbo.Kho (MaKho),
    CONSTRAINT FK_PhieuKK_NguoiLap FOREIGN KEY (NguoiLap) REFERENCES dbo.NhanVien (MaNV),
    CONSTRAINT FK_PhieuKK_NguoiDuyet FOREIGN KEY (NguoiDuyet) REFERENCES dbo.NhanVien (MaNV)
);
GO

CREATE TABLE dbo.ChiTietKiemKe (                
    MaPhieuKK       INT           NOT NULL,
    MaSP            NVARCHAR(30)  NOT NULL,
    SoLuongSo       DECIMAL(18,3) NOT NULL,       
    SoLuongThucTe   DECIMAL(18,3) NULL,           
    ChenhLech       AS (SoLuongThucTe - SoLuongSo),
    CONSTRAINT PK_ChiTietKiemKe PRIMARY KEY (MaPhieuKK, MaSP),
    CONSTRAINT CK_CTKK_SoLuongSo CHECK (SoLuongSo >= 0),
    CONSTRAINT CK_CTKK_ThucTe CHECK (SoLuongThucTe IS NULL OR SoLuongThucTe >= 0),        
    CONSTRAINT FK_CTKK_Phieu FOREIGN KEY (MaPhieuKK) REFERENCES dbo.PhieuKiemKe (MaPhieuKK),
    CONSTRAINT FK_CTKK_SanPham FOREIGN KEY (MaSP) REFERENCES dbo.SanPham (MaSP)
);
GO

-- 8. bán hàng và đổi trả
CREATE TABLE dbo.HoaDon (
    MaHoaDon          INT           IDENTITY(1,1) NOT NULL,
    SoHoaDon          NVARCHAR(30)  NOT NULL,
    MaKho             NVARCHAR(10)  NOT NULL,      
    MaKH              INT           NOT NULL,
    NguoiLap          INT           NOT NULL,      
    TongTien          DECIMAL(18,2) NOT NULL CONSTRAINT DF_HoaDon_Tong DEFAULT (0),   
    TrangThai         NVARCHAR(20)  NOT NULL CONSTRAINT DF_HoaDon_TT DEFAULT (N'NHAP'),
    NgayLap           DATETIME2(0)  NOT NULL CONSTRAINT DF_HoaDon_NgayLap DEFAULT (SYSDATETIME()),
    NgayThanhToan     DATETIME2(0)  NULL,
    HinhThucThanhToan NVARCHAR(30)  NULL,
    CONSTRAINT PK_HoaDon PRIMARY KEY (MaHoaDon),
    CONSTRAINT UQ_HoaDon_SoHoaDon UNIQUE (SoHoaDon),                                    
    CONSTRAINT CK_HoaDon_TongTien CHECK (TongTien >= 0),
    CONSTRAINT CK_HoaDon_TrangThai CHECK (TrangThai IN (N'NHAP', N'HOAN_TAT', N'CHO_DUYET_DOI_TRA',
                                                        N'DA_HUY', N'DA_DOI_TRA')),
    CONSTRAINT CK_HoaDon_ThanhToan CHECK (
    (TrangThai = N'NHAP'  AND NgayThanhToan IS NULL     AND HinhThucThanhToan IS NULL)
 OR (TrangThai <> N'NHAP' AND NgayThanhToan IS NOT NULL AND HinhThucThanhToan IS NOT NULL)
),  
    CONSTRAINT FK_HoaDon_Kho FOREIGN KEY (MaKho) REFERENCES dbo.Kho (MaKho),
    CONSTRAINT FK_HoaDon_KhachHang FOREIGN KEY (MaKH) REFERENCES dbo.KhachHang (MaKH),
    CONSTRAINT FK_HoaDon_NguoiLap FOREIGN KEY (NguoiLap) REFERENCES dbo.NhanVien (MaNV)
);
GO

CREATE TABLE dbo.ChiTietHoaDon (
    MaHoaDon      INT           NOT NULL,
    MaSP          NVARCHAR(30)  NOT NULL,
    SoLuong       DECIMAL(18,3) NOT NULL,
    DonGiaGoc     DECIMAL(18,2) NOT NULL,
    TyLeChietKhau DECIMAL(5,2)  NOT NULL CONSTRAINT DF_CTHD_CK DEFAULT (0),
    DonGiaBan     DECIMAL(18,2) NOT NULL, -- Đơn giá thực bán sau chiết khấu bậc
    ThanhTien     AS (CAST(ROUND(SoLuong * DonGiaBan, 2) AS DECIMAL(18,2))) PERSISTED,
    CONSTRAINT PK_ChiTietHoaDon PRIMARY KEY (MaHoaDon, MaSP),
    CONSTRAINT CK_CTHD_SoLuong CHECK (SoLuong > 0),
    CONSTRAINT CK_CTHD_DonGiaGoc CHECK (DonGiaGoc > 0),
    CONSTRAINT CK_CTHD_ChietKhau CHECK (TyLeChietKhau >= 0 AND TyLeChietKhau < 100),
    CONSTRAINT CK_CTHD_DonGia CHECK (DonGiaBan > 0),
    CONSTRAINT FK_CTHD_HoaDon FOREIGN KEY (MaHoaDon) REFERENCES dbo.HoaDon (MaHoaDon),
    CONSTRAINT FK_CTHD_SanPham FOREIGN KEY (MaSP) REFERENCES dbo.SanPham (MaSP)
);
GO

CREATE TABLE dbo.YeuCauHuyDoiTra (
    MaYeuCau     INT           IDENTITY(1,1) NOT NULL,
    MaHoaDon     INT           NOT NULL,
    LoaiYeuCau   NVARCHAR(10)  NOT NULL,           
    NguoiYeuCau  INT           NOT NULL,           
    NguoiDuyet   INT           NULL,               
    TrangThai    NVARCHAR(20)  NOT NULL CONSTRAINT DF_YCHDT_TT DEFAULT (N'CHO_DUYET'),
    LyDo         NVARCHAR(255) NOT NULL,
    NgayYeuCau   DATETIME2(0)  NOT NULL CONSTRAINT DF_YCHDT_Ngay DEFAULT (SYSDATETIME()),
    NgayDuyet    DATETIME2(0)  NULL,
    CONSTRAINT PK_YeuCauHuyDoiTra PRIMARY KEY (MaYeuCau),
    CONSTRAINT UQ_YCHDT_MaYeuCau_HoaDon UNIQUE (MaYeuCau, MaHoaDon),   
    CONSTRAINT CK_YCHDT_Loai CHECK (LoaiYeuCau IN (N'HUY', N'DOI_TRA')),
    CONSTRAINT CK_YCHDT_TrangThai CHECK (TrangThai IN (N'CHO_DUYET', N'DA_DUYET', N'TU_CHOI')),
    CONSTRAINT CK_YCHDT_PhanTach CHECK (NguoiDuyet IS NULL OR NguoiDuyet <> NguoiYeuCau),
    CONSTRAINT CK_YCHDT_DaDuyet CHECK (TrangThai <> N'DA_DUYET' OR NguoiDuyet IS NOT NULL),
    CONSTRAINT FK_YCHDT_HoaDon FOREIGN KEY (MaHoaDon) REFERENCES dbo.HoaDon (MaHoaDon),
    CONSTRAINT FK_YCHDT_NguoiYeuCau FOREIGN KEY (NguoiYeuCau) REFERENCES dbo.NhanVien (MaNV),
    CONSTRAINT FK_YCHDT_NguoiDuyet FOREIGN KEY (NguoiDuyet) REFERENCES dbo.NhanVien (MaNV)
);
GO

CREATE TABLE dbo.ChiTietDoiTra (                
    MaYeuCau   INT           NOT NULL,
    MaHoaDon   INT           NOT NULL,
    MaSP       NVARCHAR(30)  NOT NULL,
    SoLuongTra DECIMAL(18,3) NOT NULL,
    CONSTRAINT PK_ChiTietDoiTra PRIMARY KEY (MaYeuCau, MaSP),
    CONSTRAINT CK_CTDT_SoLuong CHECK (SoLuongTra > 0),                                     
    CONSTRAINT FK_CTDT_YeuCau FOREIGN KEY (MaYeuCau, MaHoaDon)
        REFERENCES dbo.YeuCauHuyDoiTra (MaYeuCau, MaHoaDon),                           
    CONSTRAINT FK_CTDT_ChiTietHoaDon FOREIGN KEY (MaHoaDon, MaSP)
        REFERENCES dbo.ChiTietHoaDon (MaHoaDon, MaSP)
);
GO

-- 9. tham số và nhật ký
CREATE TABLE dbo.ThamSoHeThong (
    TenThamSo  NVARCHAR(50)  NOT NULL,            
    GiaTri     NVARCHAR(255) NOT NULL,
    MoTa       NVARCHAR(255) NULL,
    CONSTRAINT PK_ThamSoHeThong PRIMARY KEY (TenThamSo)
);
GO

CREATE TABLE dbo.NhatKyKiemToan (
    MaNhatKy       BIGINT        IDENTITY(1,1) NOT NULL,
    ThoiGian       DATETIME2(3)  NOT NULL CONSTRAINT DF_NhatKy_ThoiGian DEFAULT (SYSDATETIME()),
    NguoiThucHien  NVARCHAR(50)  NULL,            
    TenBang        NVARCHAR(128) NOT NULL,
    HanhDong       NVARCHAR(20)  NOT NULL,
    KhoaBanGhi     NVARCHAR(100) NULL,
    GiaTriCu       NVARCHAR(MAX) NULL,           
    GiaTriMoi      NVARCHAR(MAX) NULL,           
    CONSTRAINT PK_NhatKyKiemToan PRIMARY KEY (MaNhatKy),
    CONSTRAINT CK_NhatKy_HanhDong CHECK (HanhDong IN (N'INSERT', N'UPDATE', N'DELETE', N'DUYET', N'TU_CHOI', N'HUY'))
);
GO
