package com.dt02.banhang.khodachinhanh.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "ChiNhanh", schema = "dbo")
public class ChiNhanh {

    @Id
    @Column(name = "MaChiNhanh", length = 10, nullable = false)
    private String maChiNhanh;

    @Column(name = "TenChiNhanh", length = 150, nullable = false)
    private String tenChiNhanh;

    @Column(name = "DiaChi", length = 255)
    private String diaChi;

    @Column(name = "TrangThai", nullable = false)
    private Boolean trangThai = true;

    public String getMaChiNhanh() { return maChiNhanh; }
    public void setMaChiNhanh(String maChiNhanh) { this.maChiNhanh = maChiNhanh; }
    public String getTenChiNhanh() { return tenChiNhanh; }
    public void setTenChiNhanh(String tenChiNhanh) { this.tenChiNhanh = tenChiNhanh; }
    public String getDiaChi() { return diaChi; }
    public void setDiaChi(String diaChi) { this.diaChi = diaChi; }
    public Boolean getTrangThai() { return trangThai; }
    public void setTrangThai(Boolean trangThai) { this.trangThai = trangThai; }
}
