package com.dt02.banhang.khodachinhanh.security;

import java.util.List;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;

/**
 * Xac thuc nguoi dung qua thu tuc dbo.usp_DangNhap_LayThongTin (UC01).
 * dt02_app bi DENY SELECT(MatKhauBam) tren bang TaiKhoan nen chi doc qua thu tuc nay,
 * sau do Spring Security tu so khop BCrypt o tang ung dung.
 */
@Service
public class SqlServerUserDetailsService implements UserDetailsService {

    private final JdbcTemplate jdbcTemplate;

    public SqlServerUserDetailsService(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    @Override
    public UserDetails loadUserByUsername(String username) throws UsernameNotFoundException {
        List<UserDetails> users = jdbcTemplate.query(
                "EXEC dbo.usp_DangNhap_LayThongTin @TenDangNhap = ?",
                (rs, rowNum) -> {
                    String tenDangNhap = rs.getString("TenDangNhap");
                    String matKhauBam = rs.getString("MatKhauBam");
                    String maVaiTro = rs.getString("MaVaiTro");
                    return User.withUsername(tenDangNhap)
                            .password(matKhauBam)
                            .authorities(new SimpleGrantedAuthority("ROLE_" + maVaiTro))
                            .build();
                },
                username
        );

        if (users.isEmpty()) {
            throw new UsernameNotFoundException("Không tìm thấy tài khoản hoạt động: " + username);
        }
        return users.getFirst();
    }
}
