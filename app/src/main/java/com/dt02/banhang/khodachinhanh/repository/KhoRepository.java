package com.dt02.banhang.khodachinhanh.repository;

import com.dt02.banhang.khodachinhanh.entity.Kho;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface KhoRepository extends JpaRepository<Kho, String> {
    List<Kho> findByMaChiNhanh(String maChiNhanh);
}
