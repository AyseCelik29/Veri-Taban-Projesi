package com.otel.rezervasyon.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "sezonfiyati")
public class SezonFiyati {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "sezon_fiyati_id")
    private Integer sezonFiyatiId;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "oda_tipi_id", nullable = false)
    private OdaTipi odaTipi;

    @Column(name = "sezon_adi", nullable = false, length = 60)
    private String sezonAdi;

    @Column(name = "baslangic_tarihi", nullable = false)
    private LocalDate baslangicTarihi;

    @Column(name = "bitis_tarihi", nullable = false)
    private LocalDate bitisTarihi;

    @Column(name = "fiyat", nullable = false, precision = 12, scale = 2)
    private BigDecimal fiyat;

    public Integer getSezonFiyatiId() { return sezonFiyatiId; }
    public void setSezonFiyatiId(Integer sezonFiyatiId) { this.sezonFiyatiId = sezonFiyatiId; }
    public OdaTipi getOdaTipi() { return odaTipi; }
    public void setOdaTipi(OdaTipi odaTipi) { this.odaTipi = odaTipi; }
    public String getSezonAdi() { return sezonAdi; }
    public void setSezonAdi(String sezonAdi) { this.sezonAdi = sezonAdi; }
    public LocalDate getBaslangicTarihi() { return baslangicTarihi; }
    public void setBaslangicTarihi(LocalDate baslangicTarihi) { this.baslangicTarihi = baslangicTarihi; }
    public LocalDate getBitisTarihi() { return bitisTarihi; }
    public void setBitisTarihi(LocalDate bitisTarihi) { this.bitisTarihi = bitisTarihi; }
    public BigDecimal getFiyat() { return fiyat; }
    public void setFiyat(BigDecimal fiyat) { this.fiyat = fiyat; }
}
