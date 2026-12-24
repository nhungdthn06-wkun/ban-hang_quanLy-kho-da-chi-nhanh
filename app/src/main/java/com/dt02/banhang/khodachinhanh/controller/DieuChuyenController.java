package com.dt02.banhang.khodachinhanh.controller;

import com.dt02.banhang.khodachinhanh.service.DieuChuyenService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import java.util.Map;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/dieu-chuyen")
@Tag(name = "4. Điều chuyển kho (Trọng tâm DT02)", description = "Nghiệp vụ 4: Giao dịch chuyển kho 2 bước (kho xuất → kho nhận)")
public class DieuChuyenController {

    private final DieuChuyenService service;

    public DieuChuyenController(DieuChuyenService service) {
        this.service = service;
    }

    public record TaoDieuChuyenReq(@NotBlank String maKhoXuat, @NotBlank String maKhoNhan) {}
    public record ChiTietJsonReq(String chiTietJson) {}

    @PostMapping
    @Operation(summary = "Tạo phiếu điều chuyển tại kho xuất (usp_DieuChuyen_Tao)")
    public Map<String, Object> tao(@Valid @RequestBody TaoDieuChuyenReq req) {
        int id = service.taoPhieu(req.maKhoXuat(), req.maKhoNhan());
        return Map.of("maPhieuDC", id);
    }

    @PostMapping("/{id}/chi-tiet")
    @Operation(summary = "Lưu chi tiết phiếu điều chuyển bằng JSON")
    public Map<String, Object> luuChiTiet(@PathVariable int id, @RequestBody ChiTietJsonReq req) {
        service.luuChiTiet(id, req.chiTietJson());
        return Map.of("message", "Đã lưu chi tiết điều chuyển", "maPhieuDC", id);
    }

    @PostMapping("/{id}/gui-duyet")
    @Operation(summary = "Gửi duyệt phiếu điều chuyển")
    public Map<String, Object> guiDuyet(@PathVariable int id) {
        service.guiDuyet(id);
        return Map.of("message", "Đã gửi duyệt phiếu điều chuyển", "maPhieuDC", id);
    }

    @PostMapping("/{id}/duyet")
    @Operation(summary = "QL kho XUẤT duyệt phiếu điều chuyển")
    public Map<String, Object> duyet(@PathVariable int id, @RequestParam(defaultValue = "true") boolean dongY) {
        service.duyet(id, dongY);
        return Map.of("message", dongY ? "Đã duyệt điều chuyển" : "Đã từ chối điều chuyển", "maPhieuDC", id);
    }

    @PostMapping("/{id}/xuat-hang")
    @Operation(summary = "NV kho xuất hàng (trừ tồn kho xuất - DIEU_CHUYEN_RA)")
    public Map<String, Object> xuatHang(@PathVariable int id) {
        service.xuatHang(id);
        return Map.of("message", "Đã xuất hàng điều chuyển (DANG_VAN_CHUYEN)", "maPhieuDC", id);
    }

    @PostMapping("/{id}/nhan-hang")
    @Operation(summary = "QL kho NHẬN xác nhận nhận hàng (cộng tồn kho nhận - DIEU_CHUYEN_VAO)")
    public Map<String, Object> nhanHang(@PathVariable int id, @RequestBody(required = false) ChiTietJsonReq req) {
        service.nhanHang(id, req == null ? null : req.chiTietJson());
        return Map.of("message", "Đã xác nhận nhận hàng (HOAN_TAT)", "maPhieuDC", id);
    }
}
