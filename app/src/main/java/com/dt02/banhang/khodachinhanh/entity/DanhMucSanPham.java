package com.dt02.banhang.khodachinhanh.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "DanhMucSanPham", schema = "dbo")
public class DanhMucSanPham {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MaDanhMuc", nullable = false)
    private Integer maDanhMuc;

    @Column(name = "TenDanhMuc", length = 150, nullable = false)
    private String tenDanhMuc;

    @Column(name = "MaDanhMucCha")
    private Integer maDanhMucCha;

    public Integer getMaDanhMuc() { return maDanhMuc; }
    public void setMaDanhMuc(Integer maDanhMuc) { this.maDanhMuc = maDanhMuc; }
    public String getTenDanhMuc() { return tenDanhMuc; }
    public void setTenDanhMuc(String tenDanhMuc) { this.tenDanhMuc = tenDanhMuc; }
    public Integer getMaDanhMucCha() { return maDanhMucCha; }
    public void setMaDanhMucCha(Integer maDanhMucCha) { this.maDanhMucCha = maDanhMucCha; }
}
