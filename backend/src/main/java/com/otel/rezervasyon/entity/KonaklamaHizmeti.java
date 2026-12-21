package com.otel.rezervasyon.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
@Table(name = "konaklamahizmeti")
public class KonaklamaHizmeti {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "konaklama_hizmeti_id")
    private Integer konaklamaHizmetiId;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "konaklama_id", nullable = false)
    private Konaklama konaklama;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "ek_hizmet_id", nullable = false)
    private EkHizmet ekHizmet;

    @Column(name = "adet", nullable = false)
    private Integer adet = 1;

    @Column(name = "birim_fiyat", nullable = false, precision = 12, scale = 2)
    private BigDecimal birimFiyat;

    @Column(name = "islem_tarihi", nullable = false)
    private LocalDateTime islemTarihi = LocalDateTime.now();

    public Integer getKonaklamaHizmetiId() { return konaklamaHizmetiId; }
    public void setKonaklamaHizmetiId(Integer konaklamaHizmetiId) { this.konaklamaHizmetiId = konaklamaHizmetiId; }
    public Konaklama getKonaklama() { return konaklama; }
    public void setKonaklama(Konaklama konaklama) { this.konaklama = konaklama; }
    public EkHizmet getEkHizmet() { return ekHizmet; }
    public void setEkHizmet(EkHizmet ekHizmet) { this.ekHizmet = ekHizmet; }
    public Integer getAdet() { return adet; }
    public void setAdet(Integer adet) { this.adet = adet; }
    public BigDecimal getBirimFiyat() { return birimFiyat; }
    public void setBirimFiyat(BigDecimal birimFiyat) { this.birimFiyat = birimFiyat; }
    public LocalDateTime getIslemTarihi() { return islemTarihi; }
    public void setIslemTarihi(LocalDateTime islemTarihi) { this.islemTarihi = islemTarihi; }
}
