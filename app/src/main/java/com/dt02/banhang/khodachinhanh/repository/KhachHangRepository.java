package com.dt02.banhang.khodachinhanh.repository;

import com.dt02.banhang.khodachinhanh.entity.KhachHang;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface KhachHangRepository extends JpaRepository<KhachHang, Integer> {
    List<KhachHang> findBySoDienThoai(String soDienThoai);
}
