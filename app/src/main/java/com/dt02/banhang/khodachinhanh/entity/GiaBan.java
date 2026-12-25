package com.dt02.banhang.khodachinhanh.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.math.BigDecimal;

@Entity
@Table(name = "GiaBan", schema = "dbo")
public class GiaBan {

    @Id
    @Column(name = "MaSP", length = 30, nullable = false)
    private String maSP;

    @Column(name = "GiaBan", precision = 18, scale = 2, nullable = false)
    private BigDecimal giaBan;

    @Column(name = "NguoiCapNhat", nullable = false)
    private Integer nguoiCapNhat;

    public String getMaSP() { return maSP; }
    public void setMaSP(String maSP) { this.maSP = maSP; }
    public BigDecimal getGiaBan() { return giaBan; }
    public void setGiaBan(BigDecimal giaBan) { this.giaBan = giaBan; }
    public Integer getNguoiCapNhat() { return nguoiCapNhat; }
    public void setNguoiCapNhat(Integer nguoiCapNhat) { this.nguoiCapNhat = nguoiCapNhat; }
}
