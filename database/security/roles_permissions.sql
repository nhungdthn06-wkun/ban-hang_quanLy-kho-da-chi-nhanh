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
--   Lần 2, sau Flyway   : tạo role và GRANT / DENY trên bảng, view, thủ tục.
--
-- Hai tài khoản (theo thống nhất của nhóm, không dùng sa trong ứng dụng):
--   dt02_migrator : chạy Flyway migration. Được tạo / sửa đối tượng trong DT02, không có quyền cấp server.
--   dt02_app      : ứng dụng Spring Boot dùng. Chỉ đọc dữ liệu, ghi danh mục và chi tiết chứng từ nháp;
--                   mọi thay đổi tồn kho, duyệt, giá bán chỉ đi qua thủ tục (ownership chaining).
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
ALTER ROLE db_ddladmin   ADD MEMBER dt02_migrator;
ALTER ROLE db_datareader ADD MEMBER dt02_migrator;
ALTER ROLE db_datawriter ADD MEMBER dt02_migrator;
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

-- ============================================================================ 4. Role cho ứng dụng
IF DATABASE_PRINCIPAL_ID(N'r_UngDung') IS NULL CREATE ROLE r_UngDung;
GO
-- Đọc mọi bảng / view, gọi mọi thủ tục và hàm
GRANT SELECT  ON SCHEMA::dbo TO r_UngDung;
GRANT EXECUTE ON SCHEMA::dbo TO r_UngDung;

-- Danh mục: thêm, sửa; không xóa cứng (BR11: ngừng hoạt động bằng cột TrangThai)
GRANT INSERT, UPDATE ON dbo.ChiNhanh       TO r_UngDung;
GRANT INSERT, UPDATE ON dbo.Kho            TO r_UngDung;
GRANT INSERT, UPDATE ON dbo.NhanVien       TO r_UngDung;
GRANT INSERT, UPDATE ON dbo.TaiKhoan       TO r_UngDung;
GRANT INSERT, UPDATE, DELETE ON dbo.PhanCongKho TO r_UngDung;
GRANT INSERT, UPDATE ON dbo.DonViTinh      TO r_UngDung;
GRANT INSERT, UPDATE ON dbo.DanhMucSanPham TO r_UngDung;
GRANT INSERT, UPDATE ON dbo.SanPham        TO r_UngDung;
GRANT INSERT, UPDATE ON dbo.NhaCungCap     TO r_UngDung;
GRANT INSERT, UPDATE ON dbo.KhachHang      TO r_UngDung;
GRANT UPDATE         ON dbo.ThamSoHeThong  TO r_UngDung;

-- Chi tiết chứng từ nháp (trigger chặn sửa khi chứng từ đã gửi duyệt / đã chốt)
GRANT INSERT, UPDATE, DELETE ON dbo.ChiTietPhieuNhap  TO r_UngDung;
GRANT INSERT, UPDATE, DELETE ON dbo.ChiTietPhieuXuat  TO r_UngDung;
GRANT INSERT, UPDATE, DELETE ON dbo.ChiTietDieuChuyen TO r_UngDung;
GRANT UPDATE                 ON dbo.ChiTietKiemKe     TO r_UngDung;

-- Bảng nhạy cảm: chỉ thay đổi qua thủ tục (BR01, BR02, BR07, BR10)
DENY INSERT, UPDATE, DELETE ON dbo.TonKho          TO r_UngDung;
DENY INSERT, UPDATE, DELETE ON dbo.GiaoDichTonKho  TO r_UngDung;
DENY INSERT, UPDATE, DELETE ON dbo.GiaBan          TO r_UngDung;
DENY INSERT, UPDATE, DELETE ON dbo.NhatKyKiemToan  TO r_UngDung;
DENY INSERT, UPDATE, DELETE ON dbo.HoaDon          TO r_UngDung;
DENY INSERT, UPDATE, DELETE ON dbo.ChiTietHoaDon   TO r_UngDung;
DENY INSERT, UPDATE, DELETE ON dbo.PhieuNhap       TO r_UngDung;
DENY INSERT, UPDATE, DELETE ON dbo.PhieuXuat       TO r_UngDung;
DENY INSERT, UPDATE, DELETE ON dbo.PhieuDieuChuyen TO r_UngDung;
DENY INSERT, UPDATE, DELETE ON dbo.PhieuKiemKe     TO r_UngDung;
DENY INSERT, UPDATE, DELETE ON dbo.YeuCauHuyDoiTra TO r_UngDung;
DENY INSERT, UPDATE, DELETE ON dbo.ChiTietDoiTra   TO r_UngDung;
-- Không cho gọi thẳng lõi tồn kho; thủ tục nghiệp vụ vẫn gọi được nhờ ownership chaining
DENY EXECUTE ON dbo.usp_BienDongTon TO r_UngDung;
GO
IF OBJECT_ID(N'dbo.flyway_schema_history', N'U') IS NOT NULL
    DENY SELECT ON dbo.flyway_schema_history TO r_UngDung;
GO
ALTER ROLE r_UngDung ADD MEMBER dt02_app;
GO

-- ============================================================================ 5. Role theo 5 tác nhân
-- Ma trận quyền theo vai trò nghiệp vụ, dùng để trình bày GRANT / DENY và kiểm thử bằng EXECUTE AS USER.
-- (Ứng dụng chỉ dùng một login dt02_app; phân quyền theo vai trò ở tầng ứng dụng + kiểm tra trong thủ tục.)
IF DATABASE_PRINCIPAL_ID(N'r_QuanTri')    IS NULL CREATE ROLE r_QuanTri;
IF DATABASE_PRINCIPAL_ID(N'r_QLChiNhanh') IS NULL CREATE ROLE r_QLChiNhanh;
IF DATABASE_PRINCIPAL_ID(N'r_QLKho')      IS NULL CREATE ROLE r_QLKho;
IF DATABASE_PRINCIPAL_ID(N'r_NVKho')      IS NULL CREATE ROLE r_NVKho;
IF DATABASE_PRINCIPAL_ID(N'r_NVBanHang')  IS NULL CREATE ROLE r_NVBanHang;
GO

-- Quyền đọc chung
GRANT SELECT ON dbo.SanPham           TO r_QuanTri, r_QLChiNhanh, r_QLKho, r_NVKho, r_NVBanHang;
GRANT SELECT ON dbo.DonViTinh         TO r_QuanTri, r_QLChiNhanh, r_QLKho, r_NVKho, r_NVBanHang;
GRANT SELECT ON dbo.DanhMucSanPham    TO r_QuanTri, r_QLChiNhanh, r_QLKho, r_NVKho, r_NVBanHang;
GRANT SELECT ON dbo.GiaBan            TO r_QuanTri, r_QLChiNhanh, r_QLKho, r_NVBanHang;
GRANT SELECT ON dbo.fn_GiaTaiThoiDiem TO r_QuanTri, r_QLChiNhanh, r_QLKho, r_NVBanHang;
GRANT SELECT ON dbo.vw_TonKho_PhamVi  TO r_QuanTri, r_QLChiNhanh, r_QLKho, r_NVKho, r_NVBanHang;
GRANT SELECT ON dbo.vw_LichSuNhapXuat TO r_QuanTri, r_QLKho, r_NVKho;
GRANT SELECT ON dbo.vw_PhieuChoDuyet  TO r_QuanTri, r_QLChiNhanh, r_QLKho;
GRANT EXECUTE ON dbo.usp_PhienLamViec_Dat TO r_QuanTri, r_QLChiNhanh, r_QLKho, r_NVKho, r_NVBanHang;

-- Quản trị viên (UC02 - UC07, UC17)
GRANT SELECT, INSERT, UPDATE ON dbo.ChiNhanh       TO r_QuanTri;
GRANT SELECT, INSERT, UPDATE ON dbo.Kho            TO r_QuanTri;
GRANT SELECT, INSERT, UPDATE ON dbo.NhanVien       TO r_QuanTri;
GRANT SELECT, INSERT, UPDATE ON dbo.TaiKhoan       TO r_QuanTri;
GRANT SELECT, INSERT, UPDATE ON dbo.NhaCungCap     TO r_QuanTri;
GRANT INSERT, UPDATE         ON dbo.SanPham        TO r_QuanTri;
GRANT SELECT, UPDATE         ON dbo.ThamSoHeThong  TO r_QuanTri;
GRANT SELECT                 ON dbo.NhatKyKiemToan TO r_QuanTri;
GRANT SELECT ON dbo.vw_NguoiDungTaiKhoan TO r_QuanTri;
GRANT SELECT ON dbo.vw_TongHopChiNhanh   TO r_QuanTri;
GRANT SELECT ON dbo.vw_DoanhThuNgay      TO r_QuanTri, r_QLChiNhanh;
GRANT EXECUTE ON dbo.usp_GiaBan_CapNhat  TO r_QuanTri;

-- Quản lý chi nhánh (UC08, UC09, UC16, UC17)
GRANT SELECT, INSERT, DELETE ON dbo.PhanCongKho       TO r_QLChiNhanh;
GRANT INSERT, UPDATE, DELETE ON dbo.ChiTietDieuChuyen TO r_QLChiNhanh;
GRANT EXECUTE ON dbo.usp_DieuChuyen_Tao      TO r_QLChiNhanh, r_QLKho;
GRANT EXECUTE ON dbo.usp_DieuChuyen_GuiDuyet TO r_QLChiNhanh, r_QLKho;
GRANT EXECUTE ON dbo.usp_DieuChuyen_Duyet    TO r_QLChiNhanh, r_QLKho;
GRANT EXECUTE ON dbo.usp_YeuCau_Duyet        TO r_QLChiNhanh;
GRANT EXECUTE ON dbo.usp_ChungTu_Huy         TO r_QLChiNhanh, r_QLKho, r_NVKho;
GRANT SELECT  ON dbo.vw_GiaTriTon            TO r_QLChiNhanh, r_QLKho;

-- Quản lý kho (UC10, UC13, UC17)
GRANT EXECUTE ON dbo.usp_PhieuNhap_Duyet TO r_QLKho;
GRANT EXECUTE ON dbo.usp_PhieuXuat_Duyet TO r_QLKho;
GRANT EXECUTE ON dbo.usp_KiemKe_Duyet    TO r_QLKho;
GRANT SELECT  ON dbo.vw_NhapXuatTon_Thang  TO r_QLKho;
GRANT SELECT  ON dbo.vw_CanhBaoSapHet      TO r_QLKho;
GRANT SELECT  ON dbo.vw_HangChamLuanChuyen TO r_QLKho;

-- Nhân viên kho (UC11, UC12); Quản lý kho cũng làm được việc của nhân viên kho
GRANT EXECUTE ON dbo.usp_PhieuNhap_Tao       TO r_NVKho, r_QLKho;
GRANT EXECUTE ON dbo.usp_PhieuNhap_GuiDuyet  TO r_NVKho, r_QLKho;
GRANT EXECUTE ON dbo.usp_PhieuXuat_Tao       TO r_NVKho, r_QLKho;
GRANT EXECUTE ON dbo.usp_PhieuXuat_GuiDuyet  TO r_NVKho, r_QLKho;
GRANT EXECUTE ON dbo.usp_KiemKe_Tao          TO r_NVKho, r_QLKho;
GRANT EXECUTE ON dbo.usp_KiemKe_GuiDuyet     TO r_NVKho, r_QLKho;
GRANT EXECUTE ON dbo.usp_DieuChuyen_XuatHang TO r_NVKho, r_QLKho;
GRANT EXECUTE ON dbo.usp_DieuChuyen_NhanHang TO r_NVKho, r_QLKho;
GRANT INSERT, UPDATE, DELETE ON dbo.ChiTietPhieuNhap TO r_NVKho, r_QLKho;
GRANT INSERT, UPDATE, DELETE ON dbo.ChiTietPhieuXuat TO r_NVKho, r_QLKho;
GRANT UPDATE ON dbo.ChiTietKiemKe     TO r_NVKho, r_QLKho;
GRANT UPDATE ON dbo.ChiTietDieuChuyen TO r_NVKho, r_QLKho;

-- Nhân viên bán hàng (UC14, UC15, UC16, UC18)
GRANT SELECT, INSERT, UPDATE ON dbo.KhachHang TO r_NVBanHang;
GRANT EXECUTE ON dbo.usp_HoaDon_Tao         TO r_NVBanHang;
GRANT EXECUTE ON dbo.usp_HoaDon_ThemSanPham TO r_NVBanHang;
GRANT EXECUTE ON dbo.usp_HoaDon_XoaSanPham  TO r_NVBanHang;
GRANT EXECUTE ON dbo.usp_HoaDon_XoaNhap     TO r_NVBanHang;
GRANT EXECUTE ON dbo.usp_HoaDon_ThanhToan   TO r_NVBanHang;
GRANT EXECUTE ON dbo.usp_YeuCau_Tao         TO r_NVBanHang;

-- Không vai trò nào được ghi trực tiếp vào tồn kho, sổ tồn kho, nhật ký
DENY INSERT, UPDATE, DELETE ON dbo.TonKho         TO r_QuanTri, r_QLChiNhanh, r_QLKho, r_NVKho, r_NVBanHang;
DENY INSERT, UPDATE, DELETE ON dbo.GiaoDichTonKho TO r_QuanTri, r_QLChiNhanh, r_QLKho, r_NVKho, r_NVBanHang;
DENY INSERT, UPDATE, DELETE ON dbo.NhatKyKiemToan TO r_QuanTri, r_QLChiNhanh, r_QLKho, r_NVKho, r_NVBanHang;
GO

-- ---------------------------------------------------------------- User demo (không có login, chỉ dùng EXECUTE AS USER)
IF DATABASE_PRINCIPAL_ID(N'u_admin')   IS NULL CREATE USER u_admin   WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'u_qlcn')    IS NULL CREATE USER u_qlcn    WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'u_qlkho')   IS NULL CREATE USER u_qlkho   WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'u_nvkho')   IS NULL CREATE USER u_nvkho   WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'u_banhang') IS NULL CREATE USER u_banhang WITHOUT LOGIN;
GO
ALTER ROLE r_QuanTri    ADD MEMBER u_admin;
ALTER ROLE r_QLChiNhanh ADD MEMBER u_qlcn;
ALTER ROLE r_QLKho      ADD MEMBER u_qlkho;
ALTER ROLE r_NVKho      ADD MEMBER u_nvkho;
ALTER ROLE r_NVBanHang  ADD MEMBER u_banhang;
GO

-- ---------------------------------------------------------------- Kiểm tra nhanh kết quả phân quyền
SELECT dp.name AS ThanhVien, r.name AS Role
FROM sys.database_role_members m
JOIN sys.database_principals r  ON r.principal_id  = m.role_principal_id
JOIN sys.database_principals dp ON dp.principal_id = m.member_principal_id
WHERE dp.name IN (N'dt02_app', N'dt02_migrator')
ORDER BY dp.name, r.name;
PRINT N'>>> Phân quyền xong.';
GO
SET NOEXEC OFF;
GO
