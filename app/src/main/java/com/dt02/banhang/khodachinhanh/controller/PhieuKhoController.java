package com.dt02.banhang.khodachinhanh.controller;

import com.dt02.banhang.khodachinhanh.service.PhieuKhoService;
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
@RequestMapping("/api/phieu-kho")
@Tag(name = "2 & 3. Nhập kho & Xuất kho khác", description = "Nghiệp vụ 2 & 3: Lập, lưu chi tiết, gửi duyệt, duyệt và hủy phiếu nhập/xuất")
public class PhieuKhoController {

    private final PhieuKhoService service;

    public PhieuKhoController(PhieuKhoService service) {
        this.service = service;
    }

    public record TaoPhieuNhapReq(@NotBlank String maKho, @NotBlank String maNCC) {}
    public record TaoPhieuXuatReq(@NotBlank String maKho, @NotBlank String loaiXuat, String maNCC) {}
    public record LuuChiTietReq(@NotBlank String chiTietJson) {}

    @PostMapping("/phieu-nhap")
    @Operation(summary = "Tạo phiếu nhập nháp (usp_PhieuNhap_Tao)")
    public Map<String, Object> taoPhieuNhap(@Valid @RequestBody TaoPhieuNhapReq req) {
        int id = service.taoPhieuNhap(req.maKho(), req.maNCC());
        return Map.of("maPhieuNhap", id);
    }

    @PostMapping("/phieu-nhap/{id}/chi-tiet")
    @Operation(summary = "Lưu chi tiết phiếu nhập bằng JSON (usp_ChungTu_LuuChiTiet)")
    public Map<String, Object> luuChiTietPN(@PathVariable int id, @Valid @RequestBody LuuChiTietReq req) {
        service.luuChiTiet("PN", id, req.chiTietJson());
        return Map.of("message", "Đã lưu chi tiết phiếu nhập", "maPhieuNhap", id);
    }

    @PostMapping("/phieu-nhap/{id}/gui-duyet")
    @Operation(summary = "Gửi duyệt phiếu nhập (usp_PhieuNhap_GuiDuyet)")
    public Map<String, Object> guiDuyetPN(@PathVariable int id) {
        service.guiDuyetPhieuNhap(id);
        return Map.of("message", "Đã gửi duyệt phiếu nhập", "maPhieuNhap", id);
    }

    @PostMapping("/phieu-nhap/{id}/duyet")
    @Operation(summary = "QL kho duyệt hoặc từ chối phiếu nhập (usp_PhieuNhap_Duyet)")
    public Map<String, Object> duyetPN(@PathVariable int id, @RequestParam(defaultValue = "true") boolean dongY) {
        service.duyetPhieuNhap(id, dongY);
        return Map.of("message", dongY ? "Đã duyệt phiếu nhập" : "Đã từ chối phiếu nhập", "maPhieuNhap", id);
    }

    @PostMapping("/phieu-xuat")
    @Operation(summary = "Tạo phiếu xuất khác nháp (HUY_HONG | HAO_HUT | TRA_NCC)")
    public Map<String, Object> taoPhieuXuat(@Valid @RequestBody TaoPhieuXuatReq req) {
        int id = service.taoPhieuXuat(req.maKho(), req.loaiXuat(), req.maNCC());
        return Map.of("maPhieuXuat", id);
    }

    @PostMapping("/phieu-xuat/{id}/chi-tiet")
    @Operation(summary = "Lưu chi tiết phiếu xuất bằng JSON")
    public Map<String, Object> luuChiTietPX(@PathVariable int id, @Valid @RequestBody LuuChiTietReq req) {
        service.luuChiTiet("PX", id, req.chiTietJson());
        return Map.of("message", "Đã lưu chi tiết phiếu xuất", "maPhieuXuat", id);
    }

    @PostMapping("/phieu-xuat/{id}/gui-duyet")
    @Operation(summary = "Gửi duyệt phiếu xuất")
    public Map<String, Object> guiDuyetPX(@PathVariable int id) {
        service.guiDuyetPhieuXuat(id);
        return Map.of("message", "Đã gửi duyệt phiếu xuất", "maPhieuXuat", id);
    }

    @PostMapping("/phieu-xuat/{id}/duyet")
    @Operation(summary = "QL kho duyệt hoặc từ chối phiếu xuất (chặn vượt tồn BR01)")
    public Map<String, Object> duyetPX(@PathVariable int id, @RequestParam(defaultValue = "true") boolean dongY) {
        service.duyetPhieuXuat(id, dongY);
        return Map.of("message", dongY ? "Đã duyệt phiếu xuất" : "Đã từ chối phiếu xuất", "maPhieuXuat", id);
    }

    @PostMapping("/{loai}/{id}/huy")
    @Operation(summary = "Hủy chứng từ chưa chốt (loai: PN | PX | DC)")
    public Map<String, Object> huy(@PathVariable String loai, @PathVariable int id) {
        service.huyChungTu(loai.toUpperCase(), id);
        return Map.of("message", "Đã hủy chứng từ", "loai", loai.toUpperCase(), "id", id);
    }
}
