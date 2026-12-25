package com.dt02.banhang.khodachinhanh.controller;

import com.dt02.banhang.khodachinhanh.service.QuanTriService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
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
@RequestMapping("/api/quan-tri")
@Tag(name = "8. Quản trị người dùng & Tham số", description = "Danh sách tài khoản (ẩn MatKhauBam), khóa/mở tài khoản, đổi mật khẩu, tham số hệ thống")
public class QuanTriController {

    private final QuanTriService service;

    public QuanTriController(QuanTriService service) {
        this.service = service;
    }

    public record DoiMatKhauReq(@NotBlank @Size(min = 6, max = 100) String matKhauMoi) {}
    public record CapNhatThamSoReq(@NotBlank String giaTri) {}

    @GetMapping("/nguoi-dung")
    @Operation(summary = "Danh sách nhân viên & tài khoản (chỉ QUAN_TRI - vw_NguoiDungTaiKhoan)")
    public List<Map<String, Object>> dsNguoiDung() {
        return service.dsNguoiDungTaiKhoan();
    }

    @PutMapping("/tai-khoan/{tenDangNhap}/trang-thai")
    @Operation(summary = "Khóa hoặc mở khóa tài khoản (chỉ QUAN_TRI - ghi audit log)")
    public Map<String, Object> capNhatTrangThai(@PathVariable String tenDangNhap, @RequestParam boolean hoatDong) {
        service.capNhatTrangThaiTaiKhoan(tenDangNhap, hoatDong);
        return Map.of("message", hoatDong ? "Đã mở khóa tài khoản" : "Đã khóa tài khoản", "tenDangNhap", tenDangNhap);
    }

    @PostMapping("/tai-khoan/doi-mat-khau")
    @Operation(summary = "Người dùng tự đổi mật khẩu (BCrypt + usp_TaiKhoan_DoiMatKhau)")
    public Map<String, Object> doiMatKhau(@Valid @RequestBody DoiMatKhauReq req) {
        service.doiMatKhau(req.matKhauMoi());
        return Map.of("message", "Đã đổi mật khẩu thành công");
    }

    @GetMapping("/tham-so")
    @Operation(summary = "Danh sách tham số hệ thống")
    public List<Map<String, Object>> dsThamSo() {
        return service.dsThamSo();
    }

    @PutMapping("/tham-so/{tenThamSo}")
    @Operation(summary = "Cập nhật giá trị tham số hệ thống (chỉ QUAN_TRI - ghi audit log)")
    public Map<String, Object> capNhatThamSo(@PathVariable String tenThamSo, @Valid @RequestBody CapNhatThamSoReq req) {
        service.capNhatThamSo(tenThamSo, req.giaTri());
        return Map.of("message", "Đã cập nhật tham số", "tenThamSo", tenThamSo, "giaTri", req.giaTri());
    }

    @PutMapping("/tai-khoan/{tenDangNhap}/mat-khau")
    @Operation(summary = "Admin đặt lại mật khẩu tài khoản (BCrypt)")
    public Map<String, Object> datLaiMatKhau(@PathVariable String tenDangNhap, @Valid @RequestBody DoiMatKhauReq req) {
        service.datLaiMatKhau(tenDangNhap, req.matKhauMoi());
        return Map.of("message", "Đã đặt lại mật khẩu cho " + tenDangNhap);
    }

    public record PhanCongReq(int maNV, @NotBlank String maKho, @NotBlank String loaiPhanCong) {}

    @GetMapping("/phan-cong")
    @Operation(summary = "Danh sách phân công nhân viên theo kho")
    public List<Map<String, Object>> dsPhanCong() {
        return service.dsPhanCong();
    }

    @PostMapping("/phan-cong")
    @Operation(summary = "Thêm phân công kho cho nhân viên (kiểm soát bởi trg_PhanCongKho_KiemTra)")
    public Map<String, Object> themPhanCong(@Valid @RequestBody PhanCongReq req) {
        service.themPhanCong(req.maNV(), req.maKho(), req.loaiPhanCong());
        return Map.of("message", "Đã lưu phân công kho thành công");
    }
}
