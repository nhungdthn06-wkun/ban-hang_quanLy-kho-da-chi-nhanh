package com.dt02.banhang.khodachinhanh.controller;

import com.dt02.banhang.khodachinhanh.service.BaoCaoService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.List;
import java.util.Map;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/bao-cao")
@Tag(name = "6. Báo cáo & Kiểm toán (Views)", description = "Nghiệp vụ 6: Đọc các view lọc phạm vi kho/chi nhánh")
public class BaoCaoController {

    private final BaoCaoService service;

    public BaoCaoController(BaoCaoService service) {
        this.service = service;
    }

    @GetMapping("/ton-kho")
    @Operation(summary = "Tồn kho chi tiết theo số lượng (vw_TonKhoChiTiet)")
    public List<Map<String, Object>> tonKho(@RequestParam(required = false) String maKho) {
        return service.tonKhoChiTiet(maKho);
    }

    @GetMapping("/canh-bao-sap-het")
    @Operation(summary = "Danh sách sản phẩm sắp hết hàng (vw_CanhBaoSapHet)")
    public List<Map<String, Object>> canhBaoSapHet(@RequestParam(required = false) String maKho) {
        return service.canhBaoSapHet(maKho);
    }

    @GetMapping("/phieu-cho-duyet")
    @Operation(summary = "Chứng từ chờ người đăng nhập duyệt / xác nhận nhận (vw_PhieuChoDuyet)")
    public List<Map<String, Object>> phieuChoDuyet() {
        return service.phieuChoDuyet();
    }

    @GetMapping("/tong-hop-chi-nhanh")
    @Operation(summary = "Tổng hợp theo chi nhánh (vw_TongHopChiNhanh)")
    public List<Map<String, Object>> tongHopChiNhanh() {
        return service.tongHopChiNhanh();
    }

    @GetMapping("/nhap-xuat-ton-thang")
    @Operation(summary = "Báo cáo nhập - xuất - tồn tháng dùng CTE & Window Function (vw_NhapXuatTon_Thang)")
    public List<Map<String, Object>> nhapXuatTonThang(@RequestParam(required = false) String maKho) {
        return service.nhapXuatTonThang(maKho);
    }

    @GetMapping("/hang-cham-luan-chuyen")
    @Operation(summary = "Danh sách hàng chậm luân chuyển (vw_HangChamLuanChuyen)")
    public List<Map<String, Object>> hangChamLuanChuyen(@RequestParam(required = false) String maKho) {
        return service.hangChamLuanChuyen(maKho);
    }

    @GetMapping("/nhat-ky-kiem-toan")
    @Operation(summary = "Nhật ký kiểm toán (chỉ QUAN_TRI - vw_NhatKyKiemToan)")
    public List<Map<String, Object>> nhatKyKiemToan() {
        return service.nhatKyKiemToan();
    }

    @GetMapping("/chung-tu")
    @Operation(summary = "Danh sách chứng từ kho trong phạm vi (PN | PX | DC | KK - vw_ChungTu)")
    public List<Map<String, Object>> dsChungTu(@RequestParam(required = false) String loai) {
        return service.dsChungTu(loai);
    }

    @GetMapping("/chung-tu/{loai}/{maPhieu}")
    @Operation(summary = "Chi tiết một chứng từ kho (vw_ChungTu_ChiTiet)")
    public List<Map<String, Object>> chiTietChungTu(
            @org.springframework.web.bind.annotation.PathVariable String loai,
            @org.springframework.web.bind.annotation.PathVariable int maPhieu
    ) {
        return service.chiTietChungTu(loai, maPhieu);
    }

    @GetMapping("/lich-su-nhap-xuat")
    @Operation(summary = "Sổ cái biến động tồn kho (vw_LichSuNhapXuat)")
    public List<Map<String, Object>> lichSuNhapXuat(
            @RequestParam(required = false) String maKho,
            @RequestParam(required = false) String maSP
    ) {
        return service.lichSuNhapXuat(maKho, maSP);
    }

    @GetMapping("/doanh-thu-ngay")
    @Operation(summary = "Doanh thu theo ngày & kho (vw_DoanhThuNgay)")
    public List<Map<String, Object>> doanhThuNgay(@RequestParam(defaultValue = "30") int soNgay) {
        return service.doanhThuNgay(soNgay);
    }

    @GetMapping("/yeu-cau-doi-tra")
    @Operation(summary = "Danh sách yêu cầu hủy / đổi trả (vw_YeuCauDoiTra)")
    public List<Map<String, Object>> dsYeuCauDoiTra() {
        return service.dsYeuCauDoiTra();
    }
}
