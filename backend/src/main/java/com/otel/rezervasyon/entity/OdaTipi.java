package com.otel.rezervasyon.entity;

import jakarta.persistence.*;

@Entity
@Table(name = "odatipi")
public class OdaTipi {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "oda_tipi_id")
    private Integer odaTipiId;

    @Column(name = "tip_adi", nullable = false, unique = true, length = 80)
    private String tipAdi;

    @Column(name = "kapasite", nullable = false)
    private Integer kapasite;

    @Column(name = "aciklama")
    private String aciklama;

    public Integer getOdaTipiId() { return odaTipiId; }
    public void setOdaTipiId(Integer odaTipiId) { this.odaTipiId = odaTipiId; }
    public String getTipAdi() { return tipAdi; }
    public void setTipAdi(String tipAdi) { this.tipAdi = tipAdi; }
    public Integer getKapasite() { return kapasite; }
    public void setKapasite(Integer kapasite) { this.kapasite = kapasite; }
    public String getAciklama() { return aciklama; }
    public void setAciklama(String aciklama) { this.aciklama = aciklama; }
}
