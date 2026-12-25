package com.dt02.banhang.khodachinhanh.controller;

import com.dt02.banhang.khodachinhanh.service.KiemKeService;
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
@RequestMapping("/api/kiem-ke")
@Tag(name = "7. Kiểm kê kho (UC13)", description = "Tạo phiếu kiểm kê (chụp tồn sổ), ghi số thực tế và duyệt cân bằng tồn")
public class KiemKeController {

    private final KiemKeService service;

    public KiemKeController(KiemKeService service) {
        this.service = service;
    }

    public record TaoKiemKeReq(@NotBlank String maKho) {}
    public record LuuThucTeReq(@NotBlank String chiTietJson) {}

    @PostMapping
    @Operation(summary = "Tạo phiếu kiểm kê (tự chụp tồn sổ - usp_KiemKe_Tao)")
    public Map<String, Object> tao(@Valid @RequestBody TaoKiemKeReq req) {
        return Map.of("maPhieuKK", service.taoPhieu(req.maKho()));
    }

    @PostMapping("/{id}/chi-tiet")
    @Operation(summary = "Ghi số lượng thực tế bằng JSON (usp_ChungTu_LuuChiTiet 'KK')")
    public Map<String, Object> luuChiTiet(@PathVariable int id, @Valid @RequestBody LuuThucTeReq req) {
        service.luuSoThucTe(id, req.chiTietJson());
        return Map.of("message", "Đã lưu số lượng thực tế kiểm kê", "maPhieuKK", id);
    }

    @PostMapping("/{id}/gui-duyet")
    @Operation(summary = "Gửi duyệt phiếu kiểm kê (usp_KiemKe_GuiDuyet)")
    public Map<String, Object> guiDuyet(@PathVariable int id) {
        service.guiDuyet(id);
        return Map.of("message", "Đã gửi duyệt phiếu kiểm kê", "maPhieuKK", id);
    }

    @PostMapping("/{id}/duyet")
    @Operation(summary = "QL kho duyệt hoặc từ chối kiểm kê (usp_KiemKe_Duyet)")
    public Map<String, Object> duyet(@PathVariable int id, @RequestParam(defaultValue = "true") boolean dongY) {
        service.duyet(id, dongY);
        return Map.of("message", dongY ? "Đã duyệt kiểm kê" : "Đã từ chối kiểm kê", "maPhieuKK", id);
    }
}
