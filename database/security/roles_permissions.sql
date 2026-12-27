-- ============================================================================
-- database/security/roles_permissions.sql  |  DT02 - Phân quyền (BR09, BR12)  |  Lê Trung Phúc
--
-- File này KHÔNG phải migration của Flyway (có tạo login và mật khẩu), mỗi thành viên tự chạy
-- trên SQL Server của mình bằng tài khoản quản trị (Windows Authentication hoặc sa).
-- Mật khẩu truyền qua biến sqlcmd, KHÔNG ghi vào file, KHÔNG đưa lên GitHub.
--
--   sqlcmd -S localhost -E -C -I -f 65001 -b -i database\security\roles_permissions.sql ^
--          -v DB=DT02 APP_PASSWORD="..." MIGRATOR_PASSWORD="..."
--
-- Chạy HAI lần (file chạy lại nhiều lần vẫn an toàn):
--   Lần 1, trước Flyway : tạo database DT02, login + user dt02_migrator và dt02_app.
--   Lần 2, sau Flyway   : tạo 3 role r_UngDung, r_BaoCao, r_QuanLyKho và cấp quyền TỐI THIỂU cho từng role.
--
-- MÔ HÌNH QUYỀN (thống nhất với phần cấu trúc của Ninh và phần ứng dụng của Pháp)
--   1. Hai login, không dùng sa:
--        dt02_migrator : chạy Flyway (tạo / sửa đối tượng, nạp seed). Không có quyền cấp server.
--        dt02_app      : Spring Boot dùng. Thành viên DUY NHẤT của role r_UngDung.
--   2. dt02_app KHÔNG có SELECT / EXECUTE trên cả schema dbo. Chỉ được:
--        - EXECUTE đúng danh sách thủ tục nghiệp vụ (không có usp_BienDongTon);
--        - SELECT các bảng danh mục + các view đã lọc theo phạm vi kho; KHÔNG đọc bảng giao dịch,
--          KHÔNG đọc cột TaiKhoan.MatKhauBam (đăng nhập đi qua usp_DangNhap_LayThongTin);
--        - INSERT / UPDATE bảng danh mục (trigger chỉ cho QUAN_TRI; khách hàng: QUAN_TRI, QL_CHI_NHANH, NV_BAN_HANG).
--      Mọi thay đổi tồn kho, chứng từ, hóa đơn, giá bán, nhật ký chỉ đi qua thủ tục (ownership chaining).
--   3. Vai trò nghiệp vụ (QUAN_TRI, QL_CHI_NHANH, QL_KHO, NV_KHO, NV_BAN_HANG) là dữ liệu trong NhanVien.MaVaiTro,
--      không phải login SQL. Backend xác thực người dùng (BCrypt + Spring Security) rồi gọi
--      usp_PhienLamViec_Dat @TenDangNhap ở đầu mỗi request; thủ tục / trigger / view đọc người thao tác
--      từ SESSION_CONTEXT. Giao diện KHÔNG truyền MaNV, không thủ tục nào nhận MaNV làm danh tính.
--   4. BA DATABASE ROLE theo chức năng (GRANT đúng danh sách, REVOKE sạch quyền cũ mỗi lần chạy):
--        r_UngDung   : backend Spring Boot (dt02_app). Mọi thủ tục nghiệp vụ, view, danh mục.
--        r_BaoCao    : công cụ báo cáo (vd. Power BI). CHỈ ĐỌC view báo cáo và danh mục; không ghi được gì.
--        r_QuanLyKho : công cụ nghiệp vụ kho. Chỉ chứng từ kho (PN, PX, DC, KK) và tồn kho;
--                      không hóa đơn, không giá bán, không tài khoản, không doanh thu.
--      Hai role sau có sẵn user kiểm thử KHÔNG CÓ LOGIN (dt02_baocao, dt02_quanlykho): không ai kết nối được bằng
--      chúng, chỉ dùng EXECUTE AS USER để chứng minh quyền (mục 6e). Khi cần dùng thật: CREATE LOGIN, CREATE USER
--      riêng rồi ALTER ROLE ... ADD MEMBER.
--      Phạm vi kho vẫn do phiên quyết định (usp_PhienLamViec_Dat), nên chỉ cấp login của hai role này cho công cụ
--      tin cậy đã tự xác thực người dùng, KHÔNG phát trực tiếp cho từng nhân viên.
--   5. Ma trận quyền nghiệp vụ (kiểm tra bên trong thủ tục):
--        Thao tác                                   | Ai được làm
--        -------------------------------------------+------------------------------------------------------
--        Danh mục, nhân viên, tài khoản, phân công, | QUAN_TRI (toàn hệ thống)
--        tham số, giá bán                           |
--        Lập / sửa / gửi duyệt PN, PX, KK           | NV_KHO hoặc QL_KHO được phân công tại kho (sửa, gửi: người lập)
--        Duyệt / từ chối PN, PX, KK                 | QL kho của kho đó, khác người lập
--        Lập điều chuyển, xuất hàng điều chuyển     | NV_KHO hoặc QL_KHO được phân công tại KHO XUẤT
--        Duyệt điều chuyển                          | QL kho của KHO XUẤT (kể cả khác chi nhánh), khác người lập
--        Xác nhận nhận hàng điều chuyển             | QL kho của KHO NHẬN (ghi vào NguoiXacNhan)
--        Hủy PN / PX / DC chưa chốt                 | Người lập hoặc QL kho của kho (DC: kho xuất)
--        Hóa đơn (tạo, thêm/bỏ dòng, thanh toán)    | NV_BAN_HANG được phân công tại kho (sửa: người lập)
--        Tạo yêu cầu hủy / đổi trả                  | NV_BAN_HANG được phân công tại kho đã bán
--        Duyệt yêu cầu hủy / đổi trả                | QL chi nhánh của chi nhánh có kho đã bán, khác người yêu cầu
--        Xem tồn kho, báo cáo, chứng từ             | QUAN_TRI: mọi kho; QL_CHI_NHANH: kho của chi nhánh;
--                                                   | vai trò khác: kho được phân công (fn_KhoDuocXem)
--      QL chi nhánh KHÔNG duyệt thay QL kho; Quản trị viên quản lý dữ liệu nhưng không duyệt chứng từ kho.
-- ============================================================================
SET NOCOUNT ON;
USE master;
GO

-- ---------------------------------------------------------------- 1. Database
IF DB_ID(N'$(DB)') IS NULL
BEGIN
    CREATE DATABASE [$(DB)];
    PRINT N'Đã tạo database $(DB).';
END;
GO
-- FULL recovery để sao lưu nhật ký giao dịch và phục hồi về một thời điểm (database/backup)
ALTER DATABASE [$(DB)] SET RECOVERY FULL;
GO

-- ---------------------------------------------------------------- 2. Login (cấp server)
-- Chạy lại file thì mật khẩu được đặt lại theo giá trị truyền vào.
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'dt02_migrator')
    CREATE LOGIN dt02_migrator WITH PASSWORD = N'$(MIGRATOR_PASSWORD)',
        DEFAULT_DATABASE = [$(DB)], CHECK_POLICY = ON, CHECK_EXPIRATION = OFF;
ELSE
    ALTER LOGIN dt02_migrator WITH PASSWORD = N'$(MIGRATOR_PASSWORD)';

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'dt02_app')
    CREATE LOGIN dt02_app WITH PASSWORD = N'$(APP_PASSWORD)',
        DEFAULT_DATABASE = [$(DB)], CHECK_POLICY = ON, CHECK_EXPIRATION = OFF;
ELSE
    ALTER LOGIN dt02_app WITH PASSWORD = N'$(APP_PASSWORD)';
GO

-- ---------------------------------------------------------------- 3. User trong DT02
USE [$(DB)];
GO
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'dt02_migrator')
    CREATE USER dt02_migrator FOR LOGIN dt02_migrator WITH DEFAULT_SCHEMA = dbo;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'dt02_app')
    CREATE USER dt02_app FOR LOGIN dt02_app WITH DEFAULT_SCHEMA = dbo;
GO

-- dt02_migrator: tạo / sửa bảng, view, thủ tục, trigger và ghi dữ liệu seed. Không phải db_owner, không phải sysadmin.
-- Đối tượng do migrator tạo trong schema dbo thuộc chủ sở hữu dbo, nên ownership chaining vẫn hoạt động.
IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members rm
    JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
    JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
    WHERE r.name = N'db_ddladmin'
      AND m.name = N'dt02_migrator'
)
BEGIN
    ALTER ROLE db_ddladmin ADD MEMBER dt02_migrator;
END;

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members rm
    JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
    JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
    WHERE r.name = N'db_datareader'
      AND m.name = N'dt02_migrator'
)
BEGIN
    ALTER ROLE db_datareader ADD MEMBER dt02_migrator;
END;

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members rm
    JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
    JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
    WHERE r.name = N'db_datawriter'
      AND m.name = N'dt02_migrator'
)
BEGIN
    ALTER ROLE db_datawriter ADD MEMBER dt02_migrator;
END;

GRANT REFERENCES ON SCHEMA::dbo TO dt02_migrator;   -- tạo khóa ngoại
GRANT EXECUTE    ON SCHEMA::dbo TO dt02_migrator;   -- seed có thể gọi thủ tục
GO

-- ---------------------------------------------------------------- Dừng ở đây nếu chưa chạy Flyway
IF OBJECT_ID(N'dbo.TonKho', N'U') IS NULL OR OBJECT_ID(N'dbo.usp_BienDongTon', N'P') IS NULL
BEGIN
    PRINT N'>>> Đã xong phần 1-3 (database, login, user).';
    PRINT N'>>> Chưa có bảng / thủ tục: chạy Flyway migrate bằng dt02_migrator, rồi chạy lại file này để phân quyền.';
    SET NOEXEC ON;
END;
GO

-- ============================================================================ 4. Dọn phân quyền của phiên bản cũ
-- Phiên bản trước có 5 role r_QuanTri... và 5 user u_admin... không gắn với ứng dụng (review mục A). Xóa đi.
DECLARE @sql NVARCHAR(MAX) = N'';
SELECT @sql += CONCAT(N'ALTER ROLE ', QUOTENAME(r.name), N' DROP MEMBER ', QUOTENAME(m.name), N';', NCHAR(10))
FROM sys.database_role_members rm
JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
WHERE r.name IN (N'r_QuanTri', N'r_QLChiNhanh', N'r_QLKho', N'r_NVKho', N'r_NVBanHang');
EXEC sys.sp_executesql @sql;
GO
DROP USER IF EXISTS u_admin;
DROP USER IF EXISTS u_qlcn;
DROP USER IF EXISTS u_qlkho;
DROP USER IF EXISTS u_nvkho;
DROP USER IF EXISTS u_banhang;
DROP ROLE IF EXISTS r_QuanTri;
DROP ROLE IF EXISTS r_QLChiNhanh;
DROP ROLE IF EXISTS r_QLKho;
DROP ROLE IF EXISTS r_NVKho;
DROP ROLE IF EXISTS r_NVBanHang;
GO

-- ============================================================================ 5. Role r_UngDung (quyền tối thiểu)
IF DATABASE_PRINCIPAL_ID(N'r_UngDung') IS NULL CREATE ROLE r_UngDung;
GO
-- Thu hồi TOÀN BỘ quyền cũ của r_UngDung (kể cả GRANT SELECT/EXECUTE trên cả schema của bản trước),
-- rồi cấp lại đúng danh sách bên dưới. Nhờ vậy chạy lại file luôn ra cùng một kết quả.
DECLARE @sql NVARCHAR(MAX) = N'';
SELECT @sql += CONCAT(N'REVOKE ', p.permission_name,
           CASE p.class
               WHEN 0 THEN N''
               WHEN 3 THEN CONCAT(N' ON SCHEMA::', QUOTENAME(SCHEMA_NAME(p.major_id)))
               ELSE CONCAT(N' ON ', QUOTENAME(OBJECT_SCHEMA_NAME(p.major_id)), N'.', QUOTENAME(OBJECT_NAME(p.major_id)),
                           CASE WHEN p.minor_id > 0
                                THEN CONCAT(N' (', QUOTENAME(COL_NAME(p.major_id, p.minor_id)), N')') ELSE N'' END)
           END, N' FROM r_UngDung;', NCHAR(10))
FROM sys.database_permissions p
WHERE p.grantee_principal_id = DATABASE_PRINCIPAL_ID(N'r_UngDung') AND p.class IN (0, 1, 3)
  AND p.permission_name <> N'CONNECT';
EXEC sys.sp_executesql @sql;
GO

-- 5a. Thủ tục nghiệp vụ được gọi (không có usp_BienDongTon: chỉ thủ tục nghiệp vụ gọi nó)
DECLARE @ThuTuc TABLE (Ten SYSNAME PRIMARY KEY);
INSERT INTO @ThuTuc VALUES
    (N'usp_DangNhap_LayThongTin'), (N'usp_PhienLamViec_Dat'), (N'usp_TaiKhoan_DoiMatKhau'), (N'usp_GiaBan_CapNhat'),
    (N'usp_PhieuNhap_Tao'), (N'usp_PhieuNhap_GuiDuyet'), (N'usp_PhieuNhap_Duyet'),
    (N'usp_PhieuXuat_Tao'), (N'usp_PhieuXuat_GuiDuyet'), (N'usp_PhieuXuat_Duyet'),
    (N'usp_ChungTu_LuuChiTiet'), (N'usp_ChungTu_Huy'),
    (N'usp_DieuChuyen_Tao'), (N'usp_DieuChuyen_GuiDuyet'), (N'usp_DieuChuyen_Duyet'),
    (N'usp_DieuChuyen_XuatHang'), (N'usp_DieuChuyen_NhanHang'),
    (N'usp_KiemKe_Tao'), (N'usp_KiemKe_GuiDuyet'), (N'usp_KiemKe_Duyet'),
    (N'usp_HoaDon_Tao'), (N'usp_HoaDon_ThemSanPham'), (N'usp_HoaDon_XoaSanPham'),
    (N'usp_HoaDon_XoaNhap'), (N'usp_HoaDon_ThanhToan'),
    (N'usp_YeuCau_Tao'), (N'usp_YeuCau_Duyet'),
    -- hàm vô hướng chỉ trả về người đang đăng nhập của CHÍNH phiên (không nhận MaNV từ ngoài vào)
    (N'fn_MaNVHienTai'), (N'fn_VaiTroHienTai');

-- 5b. View được đọc (đều lọc theo phạm vi của người trong phiên)
DECLARE @View TABLE (Ten SYSNAME PRIMARY KEY);
INSERT INTO @View VALUES
    (N'vw_TonKhoChiTiet'), (N'vw_CanhBaoSapHet'), (N'vw_LichSuNhapXuat'), (N'vw_NhapXuatTon_Thang'),
    (N'vw_HangChamLuanChuyen'), (N'vw_DoanhThuNgay'), (N'vw_TongHopChiNhanh'), (N'vw_PhieuChoDuyet'),
    (N'vw_ChungTu'), (N'vw_ChungTu_ChiTiet'), (N'vw_HoaDon'), (N'vw_HoaDon_ChiTiet'), (N'vw_YeuCauDoiTra'),
    (N'vw_NguoiDungTaiKhoan'), (N'vw_NhatKyKiemToan'), (N'fn_GiaTaiThoiDiem'),
    (N'fn_NguoiDungHienTai'), (N'fn_KhoPhamViHienTai');   -- người dùng / kho của chính phiên

-- 5c. Bảng danh mục: đọc để hiển thị danh sách chọn; ghi (trigger kiểm tra vai trò trong phiên)
DECLARE @DanhMuc TABLE (Ten SYSNAME PRIMARY KEY, Ghi NVARCHAR(40));
INSERT INTO @DanhMuc VALUES
    (N'ChiNhanh', N'INSERT, UPDATE'), (N'Kho', N'INSERT, UPDATE'), (N'VaiTro', NULL),
    (N'NhanVien', N'INSERT, UPDATE'), (N'PhanCongKho', N'INSERT, UPDATE, DELETE'),
    (N'DonViTinh', N'INSERT, UPDATE'), (N'DanhMucSanPham', N'INSERT, UPDATE'), (N'SanPham', N'INSERT, UPDATE'),
    (N'NhaCungCap', N'INSERT, UPDATE'), (N'KhachHang', N'INSERT, UPDATE'),
    (N'ThamSoHeThong', N'UPDATE'), (N'GiaBan', NULL), (N'GiaBanLichSu', NULL);

DECLARE @sql NVARCHAR(MAX) = N'', @ThieuDoiTuong NVARCHAR(MAX) = N'';
SELECT @sql += CONCAT(N'GRANT EXECUTE ON dbo.', QUOTENAME(Ten), N' TO r_UngDung;', NCHAR(10))
FROM @ThuTuc WHERE OBJECT_ID(N'dbo.' + Ten) IS NOT NULL;
SELECT @sql += CONCAT(N'GRANT SELECT ON dbo.', QUOTENAME(Ten), N' TO r_UngDung;', NCHAR(10))
FROM @View WHERE OBJECT_ID(N'dbo.' + Ten) IS NOT NULL;
SELECT @sql += CONCAT(N'GRANT SELECT', ISNULL(N', ' + Ghi, N''), N' ON dbo.', QUOTENAME(Ten), N' TO r_UngDung;', NCHAR(10))
FROM @DanhMuc WHERE OBJECT_ID(N'dbo.' + Ten, N'U') IS NOT NULL;
SELECT @ThieuDoiTuong += Ten + N' '
FROM (SELECT Ten FROM @ThuTuc UNION ALL SELECT Ten FROM @View UNION ALL SELECT Ten FROM @DanhMuc) x
WHERE OBJECT_ID(N'dbo.' + Ten) IS NULL;
EXEC sys.sp_executesql @sql;
IF @ThieuDoiTuong <> N'' PRINT N'!!! Chưa có đối tượng (kiểm tra lại Flyway): ' + @ThieuDoiTuong;
GO

-- 5d. TaiKhoan: Quản trị viên tạo / khóa tài khoản qua ứng dụng; KHÔNG ai đọc được cột MatKhauBam
GRANT SELECT (MaTaiKhoan, MaNV, TenDangNhap, TrangThai) ON dbo.TaiKhoan TO r_UngDung;
GRANT INSERT, UPDATE ON dbo.TaiKhoan TO r_UngDung;
DENY  SELECT (MatKhauBam) ON dbo.TaiKhoan TO r_UngDung;

-- 5e. Chặn tường minh (phòng khi sau này có người lỡ GRANT rộng): bảng giao dịch và nhật ký
--     chỉ thay đổi / đọc qua thủ tục và view. DENY không ảnh hưởng thủ tục, view (ownership chaining).
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.TonKho            TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.GiaoDichTonKho    TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.NhatKyKiemToan    TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.PhieuNhap         TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.ChiTietPhieuNhap  TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.PhieuXuat         TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.ChiTietPhieuXuat  TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.PhieuDieuChuyen   TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.ChiTietDieuChuyen TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.PhieuKiemKe       TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.ChiTietKiemKe     TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.HoaDon            TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.ChiTietHoaDon     TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.YeuCauHuyDoiTra   TO r_UngDung;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.ChiTietDoiTra     TO r_UngDung;
DENY INSERT, UPDATE, DELETE         ON dbo.GiaBan            TO r_UngDung;   -- giá chỉ đổi qua usp_GiaBan_CapNhat
DENY EXECUTE ON dbo.usp_BienDongTon        TO r_UngDung;
DENY SELECT  ON dbo.vw_KiemTraNhatQuanTon  TO r_UngDung;                     -- view kiểm tra dành cho DBA
GO
IF OBJECT_ID(N'dbo.flyway_schema_history', N'U') IS NOT NULL
    DENY SELECT, INSERT, UPDATE, DELETE ON dbo.flyway_schema_history TO r_UngDung;
GO
IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members rm
    JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
    JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
    WHERE r.name = N'r_UngDung'
      AND m.name = N'dt02_app'
)
BEGIN
    ALTER ROLE r_UngDung ADD MEMBER dt02_app;
END;
GO

-- ============================================================================ 5B. Role r_BaoCao và r_QuanLyKho
IF DATABASE_PRINCIPAL_ID(N'r_BaoCao')    IS NULL CREATE ROLE r_BaoCao;
IF DATABASE_PRINCIPAL_ID(N'r_QuanLyKho') IS NULL CREATE ROLE r_QuanLyKho;
IF DATABASE_PRINCIPAL_ID(N'dt02_baocao')    IS NULL CREATE USER dt02_baocao    WITHOUT LOGIN WITH DEFAULT_SCHEMA = dbo;
IF DATABASE_PRINCIPAL_ID(N'dt02_quanlykho') IS NULL CREATE USER dt02_quanlykho WITHOUT LOGIN WITH DEFAULT_SCHEMA = dbo;
GO
-- Thu hồi toàn bộ quyền cũ (cả GRANT lẫn DENY) của hai role rồi cấp lại đúng danh sách
DECLARE @sql NVARCHAR(MAX) = N'';
SELECT @sql += CONCAT(N'REVOKE ', p.permission_name,
           CASE p.class
               WHEN 0 THEN N''
               WHEN 3 THEN CONCAT(N' ON SCHEMA::', QUOTENAME(SCHEMA_NAME(p.major_id)))
               ELSE CONCAT(N' ON ', QUOTENAME(OBJECT_SCHEMA_NAME(p.major_id)), N'.', QUOTENAME(OBJECT_NAME(p.major_id)),
                           CASE WHEN p.minor_id > 0
                                THEN CONCAT(N' (', QUOTENAME(COL_NAME(p.major_id, p.minor_id)), N')') ELSE N'' END)
           END, N' FROM ', QUOTENAME(USER_NAME(p.grantee_principal_id)), N';', NCHAR(10))
FROM sys.database_permissions p
WHERE p.grantee_principal_id IN (DATABASE_PRINCIPAL_ID(N'r_BaoCao'), DATABASE_PRINCIPAL_ID(N'r_QuanLyKho'))
  AND p.class IN (0, 1, 3);
EXEC sys.sp_executesql @sql;
GO
DECLARE @Quyen TABLE (VaiTro SYSNAME, Quyen NVARCHAR(20), Ten SYSNAME, PRIMARY KEY (VaiTro, Ten));
-- r_BaoCao: chỉ đọc
INSERT INTO @Quyen
SELECT N'r_BaoCao', N'SELECT', v.Ten
FROM (VALUES (N'vw_DoanhThuNgay'), (N'vw_TongHopChiNhanh'), (N'vw_TonKhoChiTiet'), (N'vw_CanhBaoSapHet'),
             (N'vw_NhapXuatTon_Thang'), (N'vw_HangChamLuanChuyen'), (N'vw_LichSuNhapXuat'),
             (N'ChiNhanh'), (N'Kho'), (N'DanhMucSanPham'), (N'SanPham'), (N'DonViTinh')) v(Ten);
-- r_QuanLyKho: chứng từ kho và tồn kho (vai trò QL_KHO trong ma trận: lập, gửi, duyệt, xuất / nhận điều chuyển)
INSERT INTO @Quyen
SELECT N'r_QuanLyKho', N'EXECUTE', v.Ten
FROM (VALUES (N'usp_PhieuNhap_Tao'), (N'usp_PhieuNhap_GuiDuyet'), (N'usp_PhieuNhap_Duyet'),
             (N'usp_PhieuXuat_Tao'), (N'usp_PhieuXuat_GuiDuyet'), (N'usp_PhieuXuat_Duyet'),
             (N'usp_DieuChuyen_Tao'), (N'usp_DieuChuyen_GuiDuyet'), (N'usp_DieuChuyen_Duyet'),
             (N'usp_DieuChuyen_XuatHang'), (N'usp_DieuChuyen_NhanHang'),
             (N'usp_KiemKe_Tao'), (N'usp_KiemKe_GuiDuyet'), (N'usp_KiemKe_Duyet'),
             (N'usp_ChungTu_LuuChiTiet'), (N'usp_ChungTu_Huy')) v(Ten);
INSERT INTO @Quyen
SELECT N'r_QuanLyKho', N'SELECT', v.Ten
FROM (VALUES (N'vw_PhieuChoDuyet'), (N'vw_ChungTu'), (N'vw_ChungTu_ChiTiet'), (N'vw_TonKhoChiTiet'),
             (N'vw_CanhBaoSapHet'), (N'vw_LichSuNhapXuat'), (N'vw_NhapXuatTon_Thang'), (N'vw_HangChamLuanChuyen'),
             (N'Kho'), (N'DanhMucSanPham'), (N'SanPham'), (N'DonViTinh'), (N'NhaCungCap')) v(Ten);
-- Cả hai cần gắn người dùng vào phiên thì view mới trả dữ liệu (BR09)
INSERT INTO @Quyen VALUES (N'r_BaoCao', N'EXECUTE', N'usp_PhienLamViec_Dat'), (N'r_QuanLyKho', N'EXECUTE', N'usp_PhienLamViec_Dat');

DECLARE @sql NVARCHAR(MAX) = N'', @Thieu NVARCHAR(MAX) = N'';
SELECT @sql += CONCAT(N'GRANT ', Quyen, N' ON dbo.', QUOTENAME(Ten), N' TO ', QUOTENAME(VaiTro), N';', NCHAR(10))
FROM @Quyen WHERE OBJECT_ID(N'dbo.' + Ten) IS NOT NULL;
SELECT @Thieu += Ten + N' ' FROM @Quyen WHERE OBJECT_ID(N'dbo.' + Ten) IS NULL;
EXEC sys.sp_executesql @sql;
IF @Thieu <> N'' PRINT N'!!! Chưa có đối tượng (kiểm tra lại Flyway): ' + @Thieu;
GO
-- Chặn tường minh: không role nào trong hai role này ghi thẳng bảng (thủ tục vẫn ghi được nhờ ownership chaining)
DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo TO r_BaoCao;
DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo TO r_QuanLyKho;
DENY SELECT  ON dbo.TaiKhoan         TO r_BaoCao;
DENY SELECT  ON dbo.TaiKhoan         TO r_QuanLyKho;
DENY EXECUTE ON dbo.usp_BienDongTon  TO r_BaoCao;
DENY EXECUTE ON dbo.usp_BienDongTon  TO r_QuanLyKho;
GO
IF IS_ROLEMEMBER(N'r_BaoCao', N'dt02_baocao') = 0       ALTER ROLE r_BaoCao    ADD MEMBER dt02_baocao;
IF IS_ROLEMEMBER(N'r_QuanLyKho', N'dt02_quanlykho') = 0 ALTER ROLE r_QuanLyKho ADD MEMBER dt02_quanlykho;
GO

-- ============================================================================ 6. Kiểm tra kết quả phân quyền
-- 6a. Mỗi user chỉ thuộc đúng role của mình; dt02_migrator thuộc 3 role cố định
SELECT dp.name AS ThanhVien, r.name AS Role
FROM sys.database_role_members m
JOIN sys.database_principals r  ON r.principal_id  = m.role_principal_id
JOIN sys.database_principals dp ON dp.principal_id = m.member_principal_id
WHERE dp.name IN (N'dt02_app', N'dt02_migrator', N'dt02_baocao', N'dt02_quanlykho')
ORDER BY dp.name, r.name;

-- 6b. Không còn quyền cấp schema / database nào cho r_UngDung (kỳ vọng: 0 dòng)
SELECT p.class_desc, p.permission_name, p.state_desc
FROM sys.database_permissions p
WHERE p.grantee_principal_id = DATABASE_PRINCIPAL_ID(N'r_UngDung') AND p.class IN (0, 3)
  AND p.permission_name <> N'CONNECT';

-- 6c. Thủ tục usp_ trong dbo chưa được cấp cho ứng dụng (kỳ vọng: chỉ usp_BienDongTon)
SELECT o.name AS ThuTucChuaCap
FROM sys.procedures o
WHERE o.schema_id = SCHEMA_ID(N'dbo') AND o.name LIKE N'usp[_]%'
  AND NOT EXISTS (SELECT 1 FROM sys.database_permissions p
                  WHERE p.major_id = o.object_id AND p.permission_name = N'EXECUTE' AND p.state = N'G'
                    AND p.grantee_principal_id = DATABASE_PRINCIPAL_ID(N'r_UngDung'));

-- 6d. Đếm quyền đã cấp theo loại
SELECT p.permission_name, p.state_desc, COUNT(*) AS SoDoiTuong
FROM sys.database_permissions p
WHERE p.grantee_principal_id = DATABASE_PRINCIPAL_ID(N'r_UngDung')
GROUP BY p.permission_name, p.state_desc
ORDER BY p.state_desc, p.permission_name;
GO
-- 6e. Ma trận quyền THỰC TẾ của 3 role: đóng vai từng user rồi hỏi SQL Server (1 = được, 0 = không).
--     Cột KetQua so với kỳ vọng; có dòng SAI thì file báo lỗi.
IF OBJECT_ID(N'tempdb..#MaTran') IS NOT NULL DROP TABLE #MaTran;
CREATE TABLE #MaTran (STT INT, DoiTuong SYSNAME, Quyen NVARCHAR(10), KyVong CHAR(3), UngDung INT, BaoCao INT, QuanLyKho INT);
INSERT INTO #MaTran (STT, DoiTuong, Quyen, KyVong) VALUES       -- KyVong: UngDung, BaoCao, QuanLyKho
    ( 1, N'vw_TonKhoChiTiet',      N'SELECT',  '111'), ( 2, N'vw_DoanhThuNgay',      N'SELECT',  '110'),
    ( 3, N'vw_PhieuChoDuyet',      N'SELECT',  '101'), ( 4, N'vw_HoaDon',            N'SELECT',  '100'),
    ( 5, N'usp_PhieuNhap_Duyet',   N'EXECUTE', '101'), ( 6, N'usp_DieuChuyen_Duyet', N'EXECUTE', '101'),
    ( 7, N'usp_HoaDon_ThanhToan',  N'EXECUTE', '100'), ( 8, N'usp_GiaBan_CapNhat',   N'EXECUTE', '100'),
    ( 9, N'SanPham',               N'SELECT',  '111'), (10, N'SanPham',              N'UPDATE',  '100'),
    (11, N'TonKho',                N'SELECT',  '000'), (12, N'TonKho',               N'UPDATE',  '000'),
    (13, N'HoaDon',                N'SELECT',  '000'), (14, N'usp_BienDongTon',      N'EXECUTE', '000');
EXECUTE AS USER = N'dt02_app';
UPDATE #MaTran SET UngDung   = HAS_PERMS_BY_NAME(N'dbo.' + DoiTuong, N'OBJECT', Quyen);
REVERT;
EXECUTE AS USER = N'dt02_baocao';
UPDATE #MaTran SET BaoCao    = HAS_PERMS_BY_NAME(N'dbo.' + DoiTuong, N'OBJECT', Quyen);
REVERT;
EXECUTE AS USER = N'dt02_quanlykho';
UPDATE #MaTran SET QuanLyKho = HAS_PERMS_BY_NAME(N'dbo.' + DoiTuong, N'OBJECT', Quyen);
REVERT;
SELECT DoiTuong, Quyen, UngDung AS r_UngDung, BaoCao AS r_BaoCao, QuanLyKho AS r_QuanLyKho,
       CASE WHEN CONCAT(UngDung, BaoCao, QuanLyKho) = KyVong THEN N'DAT' ELSE N'SAI' END AS KetQua
FROM #MaTran ORDER BY STT;
IF EXISTS (SELECT 1 FROM #MaTran WHERE CONCAT(UngDung, BaoCao, QuanLyKho) <> KyVong)
    THROW 59997, N'Ma trận quyền không như kỳ vọng, xem bảng 6e.', 1;
PRINT N'>>> Phân quyền xong.';
GO
SET NOEXEC OFF;
GO
