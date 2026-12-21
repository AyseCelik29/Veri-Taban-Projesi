package com.otel.rezervasyon.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
@Table(name = "odeme")
public class Odeme {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "odeme_id")
    private Integer odemeId;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "konaklama_id", nullable = false)
    private Konaklama konaklama;

    @Column(name = "tutar", nullable = false, precision = 12, scale = 2)
    private BigDecimal tutar;

    @Column(name = "odeme_tarihi", nullable = false)
    private LocalDateTime odemeTarihi = LocalDateTime.now();

    @Column(name = "odeme_tipi", nullable = false, length = 25)
    private String odemeTipi;

    @Column(name = "aciklama")
    private String aciklama;

    public Integer getOdemeId() { return odemeId; }
    public void setOdemeId(Integer odemeId) { this.odemeId = odemeId; }
    public Konaklama getKonaklama() { return konaklama; }
    public void setKonaklama(Konaklama konaklama) { this.konaklama = konaklama; }
    public BigDecimal getTutar() { return tutar; }
    public void setTutar(BigDecimal tutar) { this.tutar = tutar; }
    public LocalDateTime getOdemeTarihi() { return odemeTarihi; }
    public void setOdemeTarihi(LocalDateTime odemeTarihi) { this.odemeTarihi = odemeTarihi; }
    public String getOdemeTipi() { return odemeTipi; }
    public void setOdemeTipi(String odemeTipi) { this.odemeTipi = odemeTipi; }
    public String getAciklama() { return aciklama; }
    public void setAciklama(String aciklama) { this.aciklama = aciklama; }
}
