package com.otel.rezervasyon.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
@Table(name = "konaklama")
public class Konaklama {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "konaklama_id")
    private Integer konaklamaId;

    @OneToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "rezervasyon_id", nullable = false, unique = true)
    private Rezervasyon rezervasyon;

    @Column(name = "gercek_giris_tarihi", nullable = false)
    private LocalDateTime gercekGirisTarihi = LocalDateTime.now();

    @Column(name = "gercek_cikis_tarihi")
    private LocalDateTime gercekCikisTarihi;

    @Column(name = "toplam_tutar", nullable = false, precision = 12, scale = 2)
    private BigDecimal toplamTutar = BigDecimal.ZERO;

    @Column(name = "durum", nullable = false, length = 20)
    private String durum = "AKTIF";

    public Integer getKonaklamaId() { return konaklamaId; }
    public void setKonaklamaId(Integer konaklamaId) { this.konaklamaId = konaklamaId; }
    public Rezervasyon getRezervasyon() { return rezervasyon; }
    public void setRezervasyon(Rezervasyon rezervasyon) { this.rezervasyon = rezervasyon; }
    public LocalDateTime getGercekGirisTarihi() { return gercekGirisTarihi; }
    public void setGercekGirisTarihi(LocalDateTime gercekGirisTarihi) { this.gercekGirisTarihi = gercekGirisTarihi; }
    public LocalDateTime getGercekCikisTarihi() { return gercekCikisTarihi; }
    public void setGercekCikisTarihi(LocalDateTime gercekCikisTarihi) { this.gercekCikisTarihi = gercekCikisTarihi; }
    public BigDecimal getToplamTutar() { return toplamTutar; }
    public void setToplamTutar(BigDecimal toplamTutar) { this.toplamTutar = toplamTutar; }
    public String getDurum() { return durum; }
    public void setDurum(String durum) { this.durum = durum; }
}
