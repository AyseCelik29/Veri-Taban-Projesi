package com.otel.rezervasyon.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;

@Entity
@Table(name = "ekhizmet")
public class EkHizmet {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "ek_hizmet_id")
    private Integer ekHizmetId;

    @Column(name = "hizmet_adi", nullable = false, unique = true, length = 80)
    private String hizmetAdi;

    @Column(name = "aciklama")
    private String aciklama;

    @Column(name = "birim_fiyat", nullable = false, precision = 12, scale = 2)
    private BigDecimal birimFiyat;

    @Column(name = "aktif", nullable = false)
    private Boolean aktif = true;

    public Integer getEkHizmetId() { return ekHizmetId; }
    public void setEkHizmetId(Integer ekHizmetId) { this.ekHizmetId = ekHizmetId; }
    public String getHizmetAdi() { return hizmetAdi; }
    public void setHizmetAdi(String hizmetAdi) { this.hizmetAdi = hizmetAdi; }
    public String getAciklama() { return aciklama; }
    public void setAciklama(String aciklama) { this.aciklama = aciklama; }
    public BigDecimal getBirimFiyat() { return birimFiyat; }
    public void setBirimFiyat(BigDecimal birimFiyat) { this.birimFiyat = birimFiyat; }
    public Boolean getAktif() { return aktif; }
    public void setAktif(Boolean aktif) { this.aktif = aktif; }
}
