package com.otel.rezervasyon.entity;

import jakarta.persistence.*;

@Entity
@Table(name = "oda")
public class Oda {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "oda_id")
    private Integer odaId;

    @Column(name = "oda_numarasi", nullable = false, unique = true, length = 10)
    private String odaNumarasi;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "oda_tipi_id", nullable = false)
    private OdaTipi odaTipi;

    @Column(name = "kat", nullable = false)
    private Integer kat = 1;

    @Column(name = "durum", nullable = false, length = 20)
    private String durum = "BOS";

    public Integer getOdaId() { return odaId; }
    public void setOdaId(Integer odaId) { this.odaId = odaId; }
    public String getOdaNumarasi() { return odaNumarasi; }
    public void setOdaNumarasi(String odaNumarasi) { this.odaNumarasi = odaNumarasi; }
    public OdaTipi getOdaTipi() { return odaTipi; }
    public void setOdaTipi(OdaTipi odaTipi) { this.odaTipi = odaTipi; }
    public Integer getKat() { return kat; }
    public void setKat(Integer kat) { this.kat = kat; }
    public String getDurum() { return durum; }
    public void setDurum(String durum) { this.durum = durum; }
}
