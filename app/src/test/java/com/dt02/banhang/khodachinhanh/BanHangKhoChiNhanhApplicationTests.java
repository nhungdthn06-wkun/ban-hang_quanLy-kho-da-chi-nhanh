package com.dt02.banhang.khodachinhanh;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.ActiveProfiles;

@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
@SpringBootTest
class BanHangKhoChiNhanhApplicationTests {

    @Test
    void contextLoads() {
    }
}
