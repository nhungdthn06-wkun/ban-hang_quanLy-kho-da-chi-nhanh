package com.dt02.banhang.khodachinhanh.service;

import com.dt02.banhang.khodachinhanh.entity.ChiNhanh;
import com.dt02.banhang.khodachinhanh.entity.DanhMucSanPham;
import com.dt02.banhang.khodachinhanh.entity.GiaBan;
import com.dt02.banhang.khodachinhanh.entity.KhachHang;
import com.dt02.banhang.khodachinhanh.entity.Kho;
import com.dt02.banhang.khodachinhanh.entity.NhaCungCap;
import com.dt02.banhang.khodachinhanh.entity.SanPham;
import com.dt02.banhang.khodachinhanh.repository.ChiNhanhRepository;
import com.dt02.banhang.khodachinhanh.repository.DanhMucSanPhamRepository;
import com.dt02.banhang.khodachinhanh.repository.GiaBanRepository;
import com.dt02.banhang.khodachinhanh.repository.KhachHangRepository;
import com.dt02.banhang.khodachinhanh.repository.KhoRepository;
import com.dt02.banhang.khodachinhanh.repository.NhaCungCapRepository;
import com.dt02.banhang.khodachinhanh.repository.SanPhamRepository;
import com.dt02.banhang.khodachinhanh.security.DbSessionRunner;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Map;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/**
 * Nghiep vu 1: Quan ly danh muc (qua Spring Data JPA ORM) va Gia ban (Temporal Table).
 */
@Service
public class DanhMucService {

    private final ChiNhanhRepository chiNhanhRepo;
    private final KhoRepository khoRepo;
    private final DanhMucSanPhamRepository danhMucRepo;
    private final SanPhamRepository sanPhamRepo;
    private final NhaCungCapRepository nccRepo;
    private final KhachHangRepository khachHangRepo;
    private final GiaBanRepository giaBanRepo;
    private final JdbcTemplate jdbcTemplate;
    private final DbSessionRunner sessionRunner;

    public DanhMucService(
            ChiNhanhRepository chiNhanhRepo,
            KhoRepository khoRepo,
            DanhMucSanPhamRepository danhMucRepo,
            SanPhamRepository sanPhamRepo,
            NhaCungCapRepository nccRepo,
            KhachHangRepository khachHangRepo,
            GiaBanRepository giaBanRepo,
            JdbcTemplate jdbcTemplate,
            DbSessionRunner sessionRunner
    ) {
        this.chiNhanhRepo = chiNhanhRepo;
        this.khoRepo = khoRepo;
        this.danhMucRepo = danhMucRepo;
        this.sanPhamRepo = sanPhamRepo;
        this.nccRepo = nccRepo;
        this.khachHangRepo = khachHangRepo;
        this.giaBanRepo = giaBanRepo;
        this.jdbcTemplate = jdbcTemplate;
        this.sessionRunner = sessionRunner;
    }

    public List<ChiNhanh> dsChiNhanh() { return chiNhanhRepo.findAll(); }
    public ChiNhanh luuChiNhanh(ChiNhanh cn) { return sessionRunner.execute(() -> chiNhanhRepo.save(cn)); }
    public List<Kho> dsKho(String maChiNhanh) {
        return (maChiNhanh == null || maChiNhanh.isBlank()) ? khoRepo.findAll() : khoRepo.findByMaChiNhanh(maChiNhanh);
    }
    public List<DanhMucSanPham> dsDanhMuc() { return danhMucRepo.findAll(); }
    public List<Map<String, Object>> dsDonViTinh() {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT MaDVT, TenDVT FROM dbo.DonViTinh ORDER BY MaDVT"));
    }
    public List<SanPham> dsSanPham(String tuKhoa) {
        return (tuKhoa == null || tuKhoa.isBlank()) ? sanPhamRepo.findAll() : sanPhamRepo.findByTenSPContainingIgnoreCase(tuKhoa);
    }
    public SanPham luuSanPham(SanPham sp) {
        return sessionRunner.execute(() -> sanPhamRepo.save(sp));
    }
    public List<NhaCungCap> dsNhaCungCap() { return nccRepo.findAll(); }
    public NhaCungCap luuNhaCungCap(NhaCungCap ncc) { return sessionRunner.execute(() -> nccRepo.save(ncc)); }
    public List<KhachHang> dsKhachHang(String sdt) {
        return (sdt == null || sdt.isBlank()) ? khachHangRepo.findAll() : khachHangRepo.findBySoDienThoai(sdt);
    }
    public KhachHang taoKhachHang(KhachHang kh) {
        return sessionRunner.execute(() -> khachHangRepo.save(kh));
    }
    public List<GiaBan> dsGiaBan() { return giaBanRepo.findAll(); }

    public void capNhatGiaBan(String maSP, BigDecimal giaMoi) {
        sessionRunner.executeVoid(() ->
                jdbcTemplate.update("EXEC dbo.usp_GiaBan_CapNhat @MaSP = ?, @GiaMoi = ?", maSP, giaMoi));
    }

    /**
     * Kich ban bao ve DT02: Tra gia tai thoi diem bat ky tu Temporal Table GiaBan/GiaBanLichSu.
     */
    public List<Map<String, Object>> traGiaTaiThoiDiem(String maSP, Instant thoiDiemUtc) {
        Instant target = (thoiDiemUtc != null) ? thoiDiemUtc : Instant.now();
        LocalDateTime utcDateTime = LocalDateTime.ofInstant(target, ZoneOffset.UTC);
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT MaSP, GiaBan, NguoiCapNhat, ApDungTuUTC, ApDungDenUTC FROM dbo.fn_GiaTaiThoiDiem(?, ?)",
                maSP, utcDateTime));
    }

    public List<Map<String, Object>> lichSuGiaBan(String maSP) {
        return sessionRunner.executeReadOnly(() -> jdbcTemplate.queryForList(
                "SELECT g.MaSP, g.GiaBan, g.NguoiCapNhat, nv.HoTen AS TenNguoiCapNhat, "
                        + "g.SysStartTime AS ApDungTuUTC, g.SysEndTime AS ApDungDenUTC "
                        + "FROM dbo.GiaBan FOR SYSTEM_TIME ALL g "
                        + "LEFT JOIN dbo.NhanVien nv ON nv.MaNV = g.NguoiCapNhat "
                        + "WHERE g.MaSP = ? ORDER BY g.SysStartTime DESC",
                maSP));
    }
}
