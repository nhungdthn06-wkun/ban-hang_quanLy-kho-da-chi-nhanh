package com.dt02.banhang.khodachinhanh;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.dt02.banhang.khodachinhanh.entity.KhachHang;
import com.dt02.banhang.khodachinhanh.entity.SanPham;
import com.dt02.banhang.khodachinhanh.repository.KhachHangRepository;
import com.dt02.banhang.khodachinhanh.repository.SanPhamRepository;
import com.dt02.banhang.khodachinhanh.security.SqlServerUserDetailsService;
import com.dt02.banhang.khodachinhanh.service.BanHangService;
import com.dt02.banhang.khodachinhanh.service.BaoCaoService;
import com.dt02.banhang.khodachinhanh.service.DanhMucService;
import com.dt02.banhang.khodachinhanh.service.DieuChuyenService;
import com.dt02.banhang.khodachinhanh.service.PhieuKhoService;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.Callable;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.function.Supplier;
import java.util.stream.Collectors;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.dao.DataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;

/**
 * Bo 18 ca kiem thu tu dong tang du lieu chay tren SQL Server 2022 that (Testcontainers).
 * Phu du: Schema & Seed, ORM JPA, vi pham rang buoc (CHECK/UNIQUE/BR01/BR02/BR09/BR13),
 * 6 nghiep vu chinh va 2 kich ban bao ve DT02 (dong thoi khong am ton + Temporal Table).
 */
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
@SpringBootTest
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class DT02DataLayerIntegrationTest {

    @Autowired private JdbcTemplate jdbcTemplate;
    @Autowired private KhachHangRepository khachHangRepo;
    @Autowired private SanPhamRepository sanPhamRepo;
    @Autowired private SqlServerUserDetailsService userDetailsService;
    @Autowired private PasswordEncoder passwordEncoder;
    @Autowired private DanhMucService danhMucService;
    @Autowired private PhieuKhoService phieuKhoService;
    @Autowired private DieuChuyenService dieuChuyenService;
    @Autowired private BanHangService banHangService;
    @Autowired private BaoCaoService baoCaoService;

    // ==================== Helper ====================

    private <T> T asUser(String username, String role, Supplier<T> action) {
        var auth = new UsernamePasswordAuthenticationToken(
                username, "N/A", List.of(new SimpleGrantedAuthority("ROLE_" + role)));
        var ctx = SecurityContextHolder.createEmptyContext();
        ctx.setAuthentication(auth);
        SecurityContextHolder.setContext(ctx);
        try {
            return action.get();
        } finally {
            SecurityContextHolder.clearContext();
        }
    }

    private void asUserVoid(String username, String role, Runnable action) {
        asUser(username, role, () -> {
            action.run();
            return null;
        });
    }

    private Integer extractSqlErrorCode(Throwable ex) {
        Throwable cur = ex;
        while (cur != null) {
            if (cur instanceof SQLException sqlEx) {
                return sqlEx.getErrorCode();
            }
            cur = cur.getCause();
        }
        return null;
    }

    private BigDecimal getTonKho(String maKho, String maSP) {
        List<BigDecimal> vals = jdbcTemplate.query(
                "SELECT SoLuongTon FROM dbo.TonKho WHERE MaKho = ? AND MaSP = ?",
                (rs, rowNum) -> rs.getBigDecimal(1),
                maKho, maSP);
        return vals.isEmpty() ? BigDecimal.ZERO : vals.getFirst();
    }

    private int getKhachLeId() {
        Integer id = jdbcTemplate.queryForObject(
                "SELECT MIN(MaKH) FROM dbo.KhachHang WHERE HoTen = N'Khách lẻ'", Integer.class);
        assertThat(id).isNotNull();
        return id;
    }

    // ==================== NHOM A: SCHEMA, ORM JPA & RANG BUOC ====================

    @Test
    @Order(1)
    @DisplayName("TC01: Schema 28 bang, seed >= 35k hoa don / 105k chi tiet, ton kho khop so")
    void tc01_schemaAndSeedLoadedCorrectly() {
        Integer tableCount = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0 "
                        + "AND name NOT IN ('GiaBanLichSu', 'flyway_schema_history')",
                Integer.class);
        Integer hoaDonCount = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM dbo.HoaDon", Integer.class);
        Integer cthdCount = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM dbo.ChiTietHoaDon", Integer.class);
        Integer lechTon = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM dbo.vw_KiemTraNhatQuanTon", Integer.class);

        assertThat(tableCount).isEqualTo(28);
        assertThat(hoaDonCount).isGreaterThanOrEqualTo(35_000);
        assertThat(cthdCount).isGreaterThanOrEqualTo(105_000);
        assertThat(lechTon).isZero();
    }

    @Test
    @Order(2)
    @DisplayName("TC02: CRUD KhachHang va tim kiem SanPham qua Spring Data JPA")
    void tc02_jpaCrudKhachHangAndSanPham() {
        KhachHang kh = new KhachHang();
        kh.setHoTen("Nguyễn Văn Testcontainer");
        kh.setSoDienThoai("0999888777");
        kh.setEmail("tc@dt02.vn");

        KhachHang saved = asUser("bh01.nv", "NV_BAN_HANG", () -> danhMucService.taoKhachHang(kh));
        assertThat(saved.getMaKH()).isNotNull();
        assertThat(khachHangRepo.findBySoDienThoai("0999888777")).isNotEmpty();

        List<SanPham> phones = sanPhamRepo.findByTenSPContainingIgnoreCase("iPhone");
        assertThat(phones).isNotEmpty();
    }

    @Test
    @Order(3)
    @DisplayName("TC03: Vi pham rang buoc CK_TonKho_KhongAm (SoLuongTon < 0) bi chan")
    void tc03_constraintCheckTonKhoKhongAm() {
        assertThatThrownBy(() -> jdbcTemplate.update(
                "UPDATE dbo.TonKho SET SoLuongTon = -1 WHERE MaKho = N'KHO01' AND MaSP = N'SP001'"))
                .isInstanceOf(DataAccessException.class)
                .hasMessageContaining("CK_TonKho_KhongAm");
    }

    @Test
    @Order(4)
    @DisplayName("TC04: Vi pham rang buoc CK_PhieuDC_KhacKho (kho xuat = kho nhan) bi chan")
    void tc04_constraintCheckPhieuDieuChuyenKhacKho() {
        assertThatThrownBy(() -> asUser("kho01.nv", "NV_KHO", () -> dieuChuyenService.taoPhieu("KHO01", "KHO01")))
                .isInstanceOf(DataAccessException.class);
    }

    @Test
    @Order(5)
    @DisplayName("TC05: Vi pham rang buoc UQ_TaiKhoan_TenDangNhap (trung username) bi chan")
    void tc05_constraintUniqueTenDangNhap() {
        Integer maNV = jdbcTemplate.queryForObject("SELECT TOP 1 MaNV FROM dbo.NhanVien", Integer.class);
        String validHash = "$2a$10$7EqJtq98hPqEX7fNZaFWoOcq0BrSgLcdMGnl8Palm5eMXF34wdbjS";

        assertThatThrownBy(() -> jdbcTemplate.update(
                "INSERT INTO dbo.TaiKhoan (MaNV, TenDangNhap, MatKhauBam) VALUES (?, N'admin', ?)",
                maNV, validHash))
                .isInstanceOf(DataAccessException.class);
    }

    @Test
    @Order(6)
    @DisplayName("TC06: Vi pham rang buoc gia ban <= 0 bi chan")
    void tc06_constraintCheckGiaBanDuong() {
        assertThatThrownBy(() -> asUserVoid("admin", "QUAN_TRI",
                () -> danhMucService.capNhatGiaBan("SP001", BigDecimal.ZERO)))
                .isInstanceOf(DataAccessException.class);
    }

    // ==================== NHOM B: XAC THUC & PHAN QUYEN RBAC ====================

    @Test
    @Order(7)
    @DisplayName("TC07: Dang nhap BCrypt qua usp_DangNhap_LayThongTin")
    void tc07_bcryptLoginViaStoredProcedure() {
        UserDetails admin = userDetailsService.loadUserByUsername("admin");
        assertThat(passwordEncoder.matches("Admin@123", admin.getPassword())).isTrue();
        assertThat(passwordEncoder.matches("SaiMatKhau", admin.getPassword())).isFalse();
        assertThat(admin.getAuthorities()).anyMatch(a -> a.getAuthority().equals("ROLE_QUAN_TRI"));

        assertThatThrownBy(() -> userDetailsService.loadUserByUsername("khong.ton.tai"))
                .isInstanceOf(UsernameNotFoundException.class);
    }

    @Test
    @Order(8)
    @DisplayName("TC08: Vi pham BR13 - QL kho tu lap roi tu duyet phieu bi chan (50004)")
    void tc08_br13_nguoiLapKhongTuDuyetPhieuNhap() {
        int pn = asUser("kho01.ql", "QL_KHO", () -> {
            int id = phieuKhoService.taoPhieuNhap("KHO01", "NCC01");
            phieuKhoService.luuChiTiet("PN", id, "[{\"MaSP\":\"SP001\",\"SoLuong\":1,\"DonGiaNhap\":50000}]");
            phieuKhoService.guiDuyetPhieuNhap(id);
            return id;
        });

        assertThatThrownBy(() -> asUserVoid("kho01.ql", "QL_KHO", () -> phieuKhoService.duyetPhieuNhap(pn, true)))
                .isInstanceOf(DataAccessException.class)
                .satisfies(ex -> assertThat(extractSqlErrorCode(ex)).isEqualTo(50004));
    }

    @Test
    @Order(9)
    @DisplayName("TC09: Vi pham BR09 - NV kho CN02 khong duoc lap phieu tai KHO01 (50009)")
    void tc09_br09_nvKhoChiNhanhKhacKhongLapPhieu() {
        assertThatThrownBy(() -> asUser("kho02.nv", "NV_KHO", () -> phieuKhoService.taoPhieuNhap("KHO01", "NCC01")))
                .isInstanceOf(DataAccessException.class)
                .satisfies(ex -> assertThat(extractSqlErrorCode(ex)).isEqualTo(50009));
    }

    @Test
    @Order(10)
    @DisplayName("TC10: Vi pham BR02 - QL chi nhanh khong duoc doi gia ban (50120)")
    void tc10_br02_chiQuanTriDuocDoiGiaBan() {
        assertThatThrownBy(() -> asUserVoid("cn01.ql", "QL_CHI_NHANH",
                () -> danhMucService.capNhatGiaBan("SP001", new BigDecimal("999000"))))
                .isInstanceOf(DataAccessException.class)
                .satisfies(ex -> assertThat(extractSqlErrorCode(ex)).isEqualTo(50120));
    }

    // ==================== NHOM C: 6 NGHIEP VU CHINH END-TO-END ====================

    @Test
    @Order(11)
    @DisplayName("TC11: Nghiep vu Nhap kho - tao, luu chi tiet, gui duyet, QL kho duyet tang ton")
    void tc11_phieuNhapFlowTangTonVaGhiSo() {
        BigDecimal before = getTonKho("KHO01", "SP001");

        int pn = asUser("kho01.nv", "NV_KHO", () -> {
            int id = phieuKhoService.taoPhieuNhap("KHO01", "NCC01");
            phieuKhoService.luuChiTiet("PN", id, "[{\"MaSP\":\"SP001\",\"SoLuong\":5,\"DonGiaNhap\":100000}]");
            phieuKhoService.guiDuyetPhieuNhap(id);
            return id;
        });
        asUserVoid("kho01.ql", "QL_KHO", () -> phieuKhoService.duyetPhieuNhap(pn, true));

        BigDecimal after = getTonKho("KHO01", "SP001");
        assertThat(after.subtract(before)).isEqualByComparingTo("5");
    }

    @Test
    @Order(12)
    @DisplayName("TC12: Nghiep vu Xuat kho vuot ton bi chan BR01 (50001), ton khong doi")
    void tc12_phieuXuatVuotTonBiChanBR01() {
        BigDecimal before = getTonKho("KHO01", "SP003");
        BigDecimal quaTon = before.add(BigDecimal.ONE);

        int px = asUser("kho01.nv", "NV_KHO", () -> {
            int id = phieuKhoService.taoPhieuXuat("KHO01", "HAO_HUT", null);
            phieuKhoService.luuChiTiet("PX", id,
                    "[{\"MaSP\":\"SP003\",\"SoLuong\":" + quaTon.toPlainString() + "}]");
            phieuKhoService.guiDuyetPhieuXuat(id);
            return id;
        });

        assertThatThrownBy(() -> asUserVoid("kho01.ql", "QL_KHO", () -> phieuKhoService.duyetPhieuXuat(px, true)))
                .isInstanceOf(DataAccessException.class)
                .satisfies(ex -> assertThat(extractSqlErrorCode(ex)).isEqualTo(50001));

        assertThat(getTonKho("KHO01", "SP003")).isEqualByComparingTo(before);
    }

    @Test
    @Order(13)
    @DisplayName("TC13: Nghiep vu Dieu chuyen 2 buoc KHO01 -> KHO03 (nhan thieu co ly do)")
    void tc13_dieuChuyenHaiBuocKhoXuatSangKhoNhan() {
        BigDecimal xuatBefore = getTonKho("KHO01", "SP005");
        BigDecimal nhanBefore = getTonKho("KHO03", "SP005");

        int dc = asUser("kho01.nv", "NV_KHO", () -> {
            int id = dieuChuyenService.taoPhieu("KHO01", "KHO03");
            dieuChuyenService.luuChiTiet(id, "[{\"MaSP\":\"SP005\",\"SoLuong\":4}]");
            dieuChuyenService.guiDuyet(id);
            return id;
        });
        asUserVoid("kho01.ql", "QL_KHO", () -> dieuChuyenService.duyet(dc, true));
        asUserVoid("kho01.nv", "NV_KHO", () -> dieuChuyenService.xuatHang(dc));

        assertThat(xuatBefore.subtract(getTonKho("KHO01", "SP005"))).isEqualByComparingTo("4");

        asUserVoid("kho02.ql", "QL_KHO", () -> dieuChuyenService.nhanHang(
                dc, "[{\"MaSP\":\"SP005\",\"SoLuongNhan\":3,\"LyDoChenhLech\":\"Vỡ 1 khi vận chuyển\"}]"));

        assertThat(getTonKho("KHO03", "SP005").subtract(nhanBefore)).isEqualByComparingTo("3");
    }

    @Test
    @Order(14)
    @DisplayName("TC14: Nghiep vu Ban hang tru ton + Doi tra hoan ton ve dung kho")
    void tc14_banHangVaDoiTraHoanTon() {
        int khachLe = getKhachLeId();
        BigDecimal before = getTonKho("KHO01", "SP006");

        int hd = asUser("bh01.nv", "NV_BAN_HANG", () -> {
            int id = banHangService.taoHoaDon("KHO01", khachLe);
            banHangService.themSanPham(id, "SP006", new BigDecimal("2"));
            banHangService.thanhToan(id, "TIEN_MAT");
            return id;
        });
        assertThat(before.subtract(getTonKho("KHO01", "SP006"))).isEqualByComparingTo("2");

        int yc = asUser("bh01.nv", "NV_BAN_HANG", () -> banHangService.taoYeuCauDoiTra(
                hd, "DOI_TRA", "Lỗi kỹ thuật", "[{\"MaSP\":\"SP006\",\"SoLuong\":1}]"));
        asUserVoid("cn01.ql", "QL_CHI_NHANH", () -> banHangService.duyetYeuCauDoiTra(yc, true));

        assertThat(before.subtract(getTonKho("KHO01", "SP006"))).isEqualByComparingTo("1");
    }

    @Test
    @Order(15)
    @DisplayName("TC15: Nghiep vu Bao cao - cac View tu loc dung pham vi kho/chi nhanh (BR09)")
    void tc15_baoCaoViewsLocTheoPhamViKho() {
        List<Map<String, Object>> nvKhoRows = asUser("kho01.nv", "NV_KHO", () -> baoCaoService.tonKhoChiTiet(null));
        Set<Object> nvKhos = nvKhoRows.stream().map(r -> r.get("MaKho")).collect(Collectors.toSet());
        assertThat(nvKhos).containsExactlyInAnyOrder("KHO01", "KHO02");

        List<Map<String, Object>> cn1Summary = asUser("cn01.ql", "QL_CHI_NHANH", () -> baoCaoService.tongHopChiNhanh());
        assertThat(cn1Summary).hasSize(1);
        assertThat(cn1Summary.getFirst().get("MaChiNhanh")).isEqualTo("CN01");

        List<Map<String, Object>> adminSummary = asUser("admin", "QUAN_TRI", () -> baoCaoService.tongHopChiNhanh());
        assertThat(adminSummary).hasSize(3);

        List<Map<String, Object>> nxt = asUser("kho01.ql", "QL_KHO", () -> baoCaoService.nhapXuatTonThang("KHO01"));
        assertThat(nxt).isNotEmpty();
    }

    // ==================== NHOM D: 2 KICH BAN BAO VE DT02 & DONG THOI ====================

    @Test
    @Order(16)
    @DisplayName("TC16 [DT02 Demo 1]: 2 luong song song cung mua mon cuoi SP_DEMO -> dung 1 thanh cong, khong am ton")
    void tc16_dt02Demo1_haiLuongCungMuaMonCuoiKhongAmTon() throws Exception {
        int khachLe = getKhachLeId();
        assertThat(getTonKho("KHO01", "SP_DEMO")).isEqualByComparingTo("1");

        int hdA = asUser("bh01.nv", "NV_BAN_HANG", () -> {
            int id = banHangService.taoHoaDon("KHO01", khachLe);
            banHangService.themSanPham(id, "SP_DEMO", BigDecimal.ONE);
            return id;
        });
        int hdB = asUser("bh01.nv", "NV_BAN_HANG", () -> {
            int id = banHangService.taoHoaDon("KHO01", khachLe);
            banHangService.themSanPham(id, "SP_DEMO", BigDecimal.ONE);
            return id;
        });

        CountDownLatch ready = new CountDownLatch(2);
        CountDownLatch start = new CountDownLatch(1);
        ExecutorService pool = Executors.newFixedThreadPool(2);

        try {
            Callable<Integer> taskA = () -> runConcurrentCheckout(hdA, ready, start);
            Callable<Integer> taskB = () -> runConcurrentCheckout(hdB, ready, start);

            Future<Integer> fA = pool.submit(taskA);
            Future<Integer> fB = pool.submit(taskB);

            ready.await();
            start.countDown();

            List<Integer> codes = List.of(fA.get(), fB.get());
            // 0 = thanh cong, 50001 = BR01 khong du ton kho
            assertThat(codes).containsExactlyInAnyOrder(0, 50001);
        } finally {
            pool.shutdownNow();
        }

        assertThat(getTonKho("KHO01", "SP_DEMO")).isEqualByComparingTo("0");
        Integer amTon = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM dbo.TonKho WHERE SoLuongTon < 0", Integer.class);
        Integer lechTon = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM dbo.vw_KiemTraNhatQuanTon", Integer.class);
        assertThat(amTon).isZero();
        assertThat(lechTon).isZero();
    }

    private Integer runConcurrentCheckout(int maHoaDon, CountDownLatch ready, CountDownLatch start) throws Exception {
        ready.countDown();
        start.await();
        try {
            asUserVoid("bh01.nv", "NV_BAN_HANG", () -> banHangService.thanhToan(maHoaDon, "TIEN_MAT"));
            return 0;
        } catch (DataAccessException ex) {
            Integer code = extractSqlErrorCode(ex);
            return code != null ? code : -1;
        }
    }

    @Test
    @Order(17)
    @DisplayName("TC17 [DT02 Demo 2]: Temporal Table tra gia tai thoi diem qua khu (fn_GiaTaiThoiDiem)")
    void tc17_dt02Demo2_temporalTableTraGiaTaiThoiDiemBatKy() throws Exception {
        BigDecimal giaCu = jdbcTemplate.queryForObject(
                "SELECT GiaBan FROM dbo.GiaBan WHERE MaSP = N'SP008'", BigDecimal.class);
        assertThat(giaCu).isNotNull();

        Thread.sleep(1100);
        Instant mocTruocKhiDoi = Instant.now();
        Thread.sleep(1100);

        BigDecimal giaMoi = giaCu.add(new BigDecimal("250000.00"));
        asUserVoid("admin", "QUAN_TRI", () -> danhMucService.capNhatGiaBan("SP008", giaMoi));

        List<Map<String, Object>> lichSuCu = asUser("admin", "QUAN_TRI",
                () -> danhMucService.traGiaTaiThoiDiem("SP008", mocTruocKhiDoi));
        List<Map<String, Object>> hienTai = asUser("admin", "QUAN_TRI",
                () -> danhMucService.traGiaTaiThoiDiem("SP008", Instant.now().plusSeconds(1)));

        assertThat(lichSuCu).hasSize(1);
        assertThat((BigDecimal) lichSuCu.getFirst().get("GiaBan")).isEqualByComparingTo(giaCu);
        assertThat(hienTai).hasSize(1);
        assertThat((BigDecimal) hienTai.getFirst().get("GiaBan")).isEqualByComparingTo(giaMoi);

        // Tra lai gia cu
        asUserVoid("admin", "QUAN_TRI", () -> danhMucService.capNhatGiaBan("SP008", giaCu));
    }

    @Test
    @Order(18)
    @DisplayName("TC18: 2 luong song song cung nhap san pham moi chua co dong TonKho -> tong ton chinh xac")
    void tc18_concurrentStockIncreaseOnMissingTonKhoRow() throws Exception {
        String spMoi = "SP_TC18_CONC";
        Integer dmId = jdbcTemplate.queryForObject("SELECT TOP 1 MaDanhMuc FROM dbo.DanhMucSanPham", Integer.class);
        jdbcTemplate.update(
                "INSERT INTO dbo.SanPham (MaSP, TenSP, MaDanhMuc, MaDVT) VALUES (?, N'SP Test Đồng Thời', ?, N'CAI')",
                spMoi, dmId);

        int pn1 = asUser("kho01.nv", "NV_KHO", () -> {
            int id = phieuKhoService.taoPhieuNhap("KHO01", "NCC01");
            phieuKhoService.luuChiTiet("PN", id, "[{\"MaSP\":\"" + spMoi + "\",\"SoLuong\":5,\"DonGiaNhap\":50000}]");
            phieuKhoService.guiDuyetPhieuNhap(id);
            return id;
        });
        int pn2 = asUser("kho01.nv", "NV_KHO", () -> {
            int id = phieuKhoService.taoPhieuNhap("KHO01", "NCC01");
            phieuKhoService.luuChiTiet("PN", id, "[{\"MaSP\":\"" + spMoi + "\",\"SoLuong\":7,\"DonGiaNhap\":50000}]");
            phieuKhoService.guiDuyetPhieuNhap(id);
            return id;
        });

        CountDownLatch ready = new CountDownLatch(2);
        CountDownLatch start = new CountDownLatch(1);
        ExecutorService pool = Executors.newFixedThreadPool(2);
        List<Future<Throwable>> futures = new ArrayList<>();

        try {
            for (int pnId : List.of(pn1, pn2)) {
                futures.add(pool.submit(() -> {
                    ready.countDown();
                    start.await();
                    try {
                        asUserVoid("kho01.ql", "QL_KHO", () -> phieuKhoService.duyetPhieuNhap(pnId, true));
                        return null;
                    } catch (Throwable t) {
                        return t;
                    }
                }));
            }
            ready.await();
            start.countDown();
            for (Future<Throwable> f : futures) {
                assertThat(f.get()).isNull();
            }
        } finally {
            pool.shutdownNow();
        }

        assertThat(getTonKho("KHO01", spMoi)).isEqualByComparingTo("12");
        Integer soDongTon = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.TonKho WHERE MaKho = N'KHO01' AND MaSP = ?", Integer.class, spMoi);
        Integer soDongSo = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM dbo.GiaoDichTonKho WHERE MaKho = N'KHO01' AND MaSP = ?", Integer.class, spMoi);
        assertThat(soDongTon).isEqualTo(1);
        assertThat(soDongSo).isEqualTo(2);
    }
}
