package com.dt02.banhang.khodachinhanh.controller;

import java.util.Set;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;

/**
 * Dieu huong cac trang HTML cua giao dien Thymeleaf trong app/src/main/resources/templates/.
 * Giu nguyen duong dan *.html de toan bo link <a href="phieunhap.html"> cua giao dien chay ngay.
 */
@Controller
public class WebController {

    private static final Set<String> ALLOWED_PAGES = Set.of(
            "baocaodoanhthu", "baocaodoanhthuadmin", "chinhanhkho", "dashboard",
            "dieuchuyenkho", "dieuchuyenkhoql", "doitrahuydon", "duyetkiemke",
            "duyetphieu", "duyetyeucau", "giaban", "hoadon", "hoadondalap",
            "khachhang", "kiemke", "laphoadon", "lichsugiaodich", "nguoidung",
            "nhacungcap", "nhatkyhoatdong", "phancong", "phieunhap", "phieuxuat",
            "sanpham", "saoluuphuchoi", "thamsohethong", "tongquanchinhanh",
            "tonkho", "tonkhochinhanh", "tonkhovagiatri", "tracuugia", "tracuugiavaton"
    );

    @GetMapping("/")
    public String home(Authentication auth) {
        if (auth == null || !auth.isAuthenticated()) {
            return "redirect:/login.html";
        }
        return "redirect:" + homeUrlFor(auth);
    }

    @GetMapping({"/login", "/login.html"})
    public String loginPage() {
        return "login";
    }

    @GetMapping("/{page:[a-zA-Z0-9_-]+}.html")
    public String renderPage(@PathVariable String page) {
        if (!ALLOWED_PAGES.contains(page)) {
            return "redirect:/";
        }
        return page;
    }

    public static String homeUrlFor(Authentication auth) {
        for (GrantedAuthority ga : auth.getAuthorities()) {
            switch (ga.getAuthority()) {
                case "ROLE_QUAN_TRI":
                    return "/nguoidung.html";
                case "ROLE_QL_CHI_NHANH":
                    return "/tongquanchinhanh.html";
                case "ROLE_QL_KHO":
                    return "/duyetphieu.html";
                case "ROLE_NV_KHO":
                    return "/phieunhap.html";
                case "ROLE_NV_BAN_HANG":
                    return "/laphoadon.html";
                default:
                    break;
            }
        }
        return "/login.html";
    }
}
