package com.dt02.banhang.khodachinhanh.controller;

import com.dt02.banhang.khodachinhanh.service.BanHangService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/ban-hang")
@Tag(name = "5. Bán hàng & Đổi trả (BR01)", description = "Nghiệp vụ 5: Lập/thanh toán hóa đơn chống âm tồn và duyệt hủy/đổi trả")
public class BanHangController {

    private final BanHangService service;

    public BanHangController(BanHangService service) {
        this.service = service;
    }

    public record TaoHoaDonReq(@NotBlank String maKho, @NotNull Integer maKH) {}
    public record ThemSanPhamReq(@NotBlank String maSP, @NotNull @DecimalMin("0.001") BigDecimal soLuong) {}
    public record ThanhToanReq(@NotBlank String hinhThucThanhToan) {}
    public record TaoYeuCauReq(@NotNull Integer maHoaDon, @NotBlank String loaiYeuCau, @NotBlank String lyDo, String chiTietJson) {}

    @GetMapping("/hoa-don")
    @Operation(summary = "Danh sách hóa đơn trong phạm vi (vw_HoaDon)")
    public List<Map<String, Object>> dsHoaDon() { return service.dsHoaDon(); }

    @GetMapping("/hoa-don/{id}/chi-tiet")
    @Operation(summary = "Chi tiết hóa đơn kèm số lượng còn được trả (vw_HoaDon_ChiTiet)")
    public List<Map<String, Object>> chiTiet(@PathVariable int id) { return service.chiTietHoaDon(id); }

    @PostMapping("/hoa-don")
    @Operation(summary = "Tạo hóa đơn nháp (usp_HoaDon_Tao)")
    public Map<String, Object> taoHoaDon(@Valid @RequestBody TaoHoaDonReq req) {
        return Map.of("maHoaDon", service.taoHoaDon(req.maKho(), req.maKH()));
    }

    @PostMapping("/hoa-don/{id}/san-pham")
    @Operation(summary = "Thêm sản phẩm vào hóa đơn nháp (giữ giá bán hiện tại - BR02)")
    public Map<String, Object> themSP(@PathVariable int id, @Valid @RequestBody ThemSanPhamReq req) {
        service.themSanPham(id, req.maSP(), req.soLuong());
        return Map.of("message", "Đã thêm sản phẩm vào hóa đơn", "maHoaDon", id, "maSP", req.maSP());
    }

    @DeleteMapping("/hoa-don/{id}/san-pham/{maSP}")
    @Operation(summary = "Xóa sản phẩm khỏi hóa đơn nháp")
    public Map<String, Object> xoaSP(@PathVariable int id, @PathVariable String maSP) {
        service.xoaSanPham(id, maSP);
        return Map.of("message", "Đã xóa sản phẩm", "maHoaDon", id, "maSP", maSP);
    }

    @PostMapping("/hoa-don/{id}/thanh-toan")
    @Operation(summary = "Thanh toán hóa đơn — trừ tồn nguyên tử chống âm tồn (usp_HoaDon_ThanhToan)")
    public Map<String, Object> thanhToan(@PathVariable int id, @Valid @RequestBody ThanhToanReq req) {
        service.thanhToan(id, req.hinhThucThanhToan());
        return Map.of("message", "Thanh toán hóa đơn thành công", "maHoaDon", id);
    }

    @DeleteMapping("/hoa-don/{id}")
    @Operation(summary = "Xóa hóa đơn nháp chưa thanh toán")
    public Map<String, Object> xoaNhap(@PathVariable int id) {
        service.xoaNhap(id);
        return Map.of("message", "Đã xóa hóa đơn nháp", "maHoaDon", id);
    }

    @PostMapping("/yeu-cau-doi-tra")
    @Operation(summary = "Tạo yêu cầu hủy / đổi trả hóa đơn (usp_YeuCau_Tao)")
    public Map<String, Object> taoYeuCau(@Valid @RequestBody TaoYeuCauReq req) {
        int id = service.taoYeuCauDoiTra(req.maHoaDon(), req.loaiYeuCau(), req.lyDo(), req.chiTietJson());
        return Map.of("maYeuCau", id);
    }

    @PostMapping("/yeu-cau-doi-tra/{id}/duyet")
    @Operation(summary = "QL chi nhánh duyệt hoặc từ chối yêu cầu hủy/đổi trả (usp_YeuCau_Duyet)")
    public Map<String, Object> duyetYeuCau(@PathVariable int id, @RequestParam(defaultValue = "true") boolean dongY) {
        service.duyetYeuCauDoiTra(id, dongY);
        return Map.of("message", dongY ? "Đã duyệt yêu cầu" : "Đã từ chối yêu cầu", "maYeuCau", id);
    }
}
