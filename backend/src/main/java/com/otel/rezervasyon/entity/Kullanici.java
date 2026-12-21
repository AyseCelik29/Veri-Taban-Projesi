package com.otel.rezervasyon.entity;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "kullanici")
public class Kullanici {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "kullanici_id")
    private Integer kullaniciId;

    @Column(name = "ad", nullable = false, length = 60)
    private String ad;

    @Column(name = "soyad", nullable = false, length = 60)
    private String soyad;

    @JsonProperty("ePosta")
    @Column(name = "e_posta", nullable = false, unique = true, length = 120)
    private String ePosta;

    @JsonIgnore
    @Column(name = "sifre_hash", nullable = false, length = 255)
    private String sifreHash;

    @Column(name = "rol", nullable = false, length = 20)
    private String rol = "MISAFIR";

    @Column(name = "aktif", nullable = false)
    private Boolean aktif = true;

    @Column(name = "olusturma_tarihi", nullable = false)
    private LocalDateTime olusturmaTarihi = LocalDateTime.now();

    public Integer getKullaniciId() { return kullaniciId; }
    public void setKullaniciId(Integer kullaniciId) { this.kullaniciId = kullaniciId; }
    public String getAd() { return ad; }
    public void setAd(String ad) { this.ad = ad; }
    public String getSoyad() { return soyad; }
    public void setSoyad(String soyad) { this.soyad = soyad; }
    @JsonProperty("ePosta")
    public String getEPosta() { return ePosta; }
    @JsonProperty("ePosta")
    public void setEPosta(String ePosta) { this.ePosta = ePosta; }
    public String getSifreHash() { return sifreHash; }
    public void setSifreHash(String sifreHash) { this.sifreHash = sifreHash; }
    public String getRol() { return rol; }
    public void setRol(String rol) { this.rol = rol; }
    public Boolean getAktif() { return aktif; }
    public void setAktif(Boolean aktif) { this.aktif = aktif; }
    public LocalDateTime getOlusturmaTarihi() { return olusturmaTarihi; }
    public void setOlusturmaTarihi(LocalDateTime olusturmaTarihi) { this.olusturmaTarihi = olusturmaTarihi; }
}
