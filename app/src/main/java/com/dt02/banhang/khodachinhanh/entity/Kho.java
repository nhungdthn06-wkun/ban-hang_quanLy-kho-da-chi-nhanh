package com.dt02.banhang.khodachinhanh.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "Kho", schema = "dbo")
public class Kho {

    @Id
    @Column(name = "MaKho", length = 10, nullable = false)
    private String maKho;

    @Column(name = "TenKho", length = 150, nullable = false)
    private String tenKho;

    @Column(name = "MaChiNhanh", length = 10, nullable = false)
    private String maChiNhanh;

    @Column(name = "TrangThai", nullable = false)
    private Boolean trangThai = true;

    public String getMaKho() { return maKho; }
    public void setMaKho(String maKho) { this.maKho = maKho; }
    public String getTenKho() { return tenKho; }
    public void setTenKho(String tenKho) { this.tenKho = tenKho; }
    public String getMaChiNhanh() { return maChiNhanh; }
    public void setMaChiNhanh(String maChiNhanh) { this.maChiNhanh = maChiNhanh; }
    public Boolean getTrangThai() { return trangThai; }
    public void setTrangThai(Boolean trangThai) { this.trangThai = trangThai; }
}
