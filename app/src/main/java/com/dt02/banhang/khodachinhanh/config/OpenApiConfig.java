package com.dt02.banhang.khodachinhanh.config;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Contact;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.security.SecurityRequirement;
import io.swagger.v3.oas.models.security.SecurityScheme;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class OpenApiConfig {

    public static final String BASIC_AUTH = "basicAuth";

    @Bean
    public OpenAPI dt02OpenAPI() {
        return new OpenAPI()
                .info(new Info()
                        .title("DT02 - Bán hàng và Kho đa chi nhánh API")
                        .version("1.0.0")
                        .description("REST API cho Đồ án Cơ sở dữ liệu DT02 (Java 21 · Spring Boot · JPA · SQL Server 2022). "
                                + "Đăng nhập bằng HTTP Basic với tài khoản seed (vd: admin, kho01.nv, kho01.ql, bh01.nv, cn01.ql / Admin@123).")
                        .contact(new Contact().name("Nhóm DT02 - UTT")))
                .addSecurityItem(new SecurityRequirement().addList(BASIC_AUTH))
                .components(new Components()
                        .addSecuritySchemes(BASIC_AUTH, new SecurityScheme()
                                .type(SecurityScheme.Type.HTTP)
                                .scheme("basic")));
    }
}
