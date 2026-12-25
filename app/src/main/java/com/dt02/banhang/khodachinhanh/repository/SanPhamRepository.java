package com.dt02.banhang.khodachinhanh.repository;

import com.dt02.banhang.khodachinhanh.entity.SanPham;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SanPhamRepository extends JpaRepository<SanPham, String> {
    List<SanPham> findByTenSPContainingIgnoreCase(String keyword);
}
