package com.dt02.banhang.khodachinhanh.controller;

import com.dt02.banhang.khodachinhanh.entity.ChiNhanh;
import com.dt02.banhang.khodachinhanh.entity.DanhMucSanPham;
import com.dt02.banhang.khodachinhanh.entity.GiaBan;
import com.dt02.banhang.khodachinhanh.entity.KhachHang;
import com.dt02.banhang.khodachinhanh.entity.Kho;
import com.dt02.banhang.khodachinhanh.entity.NhaCungCap;
import com.dt02.banhang.khodachinhanh.entity.SanPham;
import com.dt02.banhang.khodachinhanh.service.DanhMucService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/danh-muc")
@Tag(name = "1. Danh mục & Giá bán (ORM + Temporal)", description = "Nghiệp vụ 1: CRUD danh mục qua JPA và tra giá quá khứ Temporal Table")
public class DanhMucController {

    private final DanhMucService service;

    public DanhMucController(DanhMucService service) {
        this.service = service;
    }

    public record CapNhatGiaRequest(
            @NotBlank String maSP,
            @NotNull @DecimalMin("0.01") BigDecimal giaBan
    ) {}

    @GetMapping("/chi-nhanh")
    @Operation(summary = "Danh sách chi nhánh (JPA)")
    public List<ChiNhanh> dsChiNhanh() { return service.dsChiNhanh(); }

    @PostMapping("/chi-nhanh")
    @Operation(summary = "Thêm/cập nhật chi nhánh (chỉ QUAN_TRI)")
    public ChiNhanh luuChiNhanh(@RequestBody ChiNhanh cn) { return service.luuChiNhanh(cn); }

    @GetMapping("/kho")
    @Operation(summary = "Danh sách kho theo chi nhánh (JPA)")
    public List<Kho> dsKho(@RequestParam(required = false) String maChiNhanh) { return service.dsKho(maChiNhanh); }

    @GetMapping("/danh-muc-sp")
    @Operation(summary = "Danh mục sản phẩm dạng cây (JPA)")
    public List<DanhMucSanPham> dsDanhMuc() { return service.dsDanhMuc(); }

    @GetMapping("/don-vi-tinh")
    @Operation(summary = "Danh sách đơn vị tính")
    public List<Map<String, Object>> dsDonViTinh() { return service.dsDonViTinh(); }

    @GetMapping("/san-pham")
    @Operation(summary = "Danh sách / tìm kiếm sản phẩm (JPA)")
    public List<SanPham> dsSanPham(@RequestParam(required = false) String q) { return service.dsSanPham(q); }

    @PostMapping("/san-pham")
    @Operation(summary = "Thêm/cập nhật sản phẩm (chỉ QUAN_TRI - kiểm soát bởi trigger)")
    public SanPham luuSanPham(@RequestBody SanPham sp) { return service.luuSanPham(sp); }

    @GetMapping("/nha-cung-cap")
    @Operation(summary = "Danh sách nhà cung cấp (JPA)")
    public List<NhaCungCap> dsNcc() { return service.dsNhaCungCap(); }

    @PostMapping("/nha-cung-cap")
    @Operation(summary = "Thêm/cập nhật nhà cung cấp (chỉ QUAN_TRI)")
    public NhaCungCap luuNcc(@RequestBody NhaCungCap ncc) { return service.luuNhaCungCap(ncc); }

    @GetMapping("/khach-hang")
    @Operation(summary = "Danh sách / tìm khách hàng theo SĐT (JPA)")
    public List<KhachHang> dsKhachHang(@RequestParam(required = false) String sdt) { return service.dsKhachHang(sdt); }

    @PostMapping("/khach-hang")
    @Operation(summary = "Thêm khách hàng mới (JPA)")
    public KhachHang taoKhachHang(@RequestBody KhachHang kh) { return service.taoKhachHang(kh); }

    @GetMapping("/gia-ban")
    @Operation(summary = "Bảng giá bán hiện hành (JPA)")
    public List<GiaBan> dsGiaBan() { return service.dsGiaBan(); }

    @PutMapping("/gia-ban")
    @Operation(summary = "Cập nhật giá bán qua usp_GiaBan_CapNhat (chỉ QUAN_TRI - BR02)")
    public Map<String, Object> capNhatGia(@Valid @RequestBody CapNhatGiaRequest req) {
        service.capNhatGiaBan(req.maSP(), req.giaBan());
        return Map.of("message", "Cập nhật giá bán thành công", "maSP", req.maSP(), "giaBan", req.giaBan());
    }

    @GetMapping("/gia-ban/{maSP}/tai-thoi-diem")
    @Operation(summary = "Tra giá tại thời điểm bất kỳ UTC (Temporal Table - kịch bản bảo vệ DT02)")
    public List<Map<String, Object>> traGiaTaiThoiDiem(
            @PathVariable String maSP,
            @RequestParam(required = false) Instant atUtc
    ) {
        return service.traGiaTaiThoiDiem(maSP, atUtc);
    }

    @GetMapping("/gia-ban/{maSP}/lich-su")
    @Operation(summary = "Toàn bộ lịch sử biến động giá bán từ Temporal Table (FOR SYSTEM_TIME ALL)")
    public List<Map<String, Object>> lichSuGia(@PathVariable String maSP) {
        return service.lichSuGiaBan(maSP);
    }
}
