package com.dt02.banhang.khodachinhanh.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "SanPham", schema = "dbo")
public class SanPham {

    @Id
    @Column(name = "MaSP", length = 30, nullable = false)
    private String maSP;

    @Column(name = "TenSP", length = 200, nullable = false)
    private String tenSP;

    @Column(name = "MaDanhMuc", nullable = false)
    private Integer maDanhMuc;

    @Column(name = "MaDVT", length = 10, nullable = false)
    private String maDVT;

    @Column(name = "TrangThai", nullable = false)
    private Boolean trangThai = true;

    public String getMaSP() { return maSP; }
    public void setMaSP(String maSP) { this.maSP = maSP; }
    public String getTenSP() { return tenSP; }
    public void setTenSP(String tenSP) { this.tenSP = tenSP; }
    public Integer getMaDanhMuc() { return maDanhMuc; }
    public void setMaDanhMuc(Integer maDanhMuc) { this.maDanhMuc = maDanhMuc; }
    public String getMaDVT() { return maDVT; }
    public void setMaDVT(String maDVT) { this.maDVT = maDVT; }
    public Boolean getTrangThai() { return trangThai; }
    public void setTrangThai(Boolean trangThai) { this.trangThai = trangThai; }
}
