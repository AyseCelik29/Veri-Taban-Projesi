package com.otel.rezervasyon.repository;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DataSourceUtils;
import org.springframework.stereotype.Repository;

import javax.sql.DataSource;
import java.math.BigDecimal;
import java.sql.*;
import java.sql.Date;
import java.time.LocalDate;
import java.util.*;

/**
 * Dogrudan PostgreSQL Stored Procedure (CALL sp_...) ve View (SELECT * FROM vw_...)
 * cagrilari icin ozel JDBC repository katmani.
 */
@Repository
public class StoredProcedureRepository {

    private final DataSource dataSource;
    private final JdbcTemplate jdbcTemplate;

    public StoredProcedureRepository(DataSource dataSource, JdbcTemplate jdbcTemplate) {
        this.dataSource = dataSource;
        this.jdbcTemplate = jdbcTemplate;
    }

    /**
     * SP 1: sp_musait_odalari_getir
     * Verilen tarih araligi ve opsiyonel oda tipine gore musait odalari ve sezon fiyat toplamini dondurur.
     */
    public List<Map<String, Object>> callMusaitOdalariGetir(LocalDate giris, LocalDate cikis, Integer odaTipiId) {
        String cursorName = "cur_musait_odalar";
        try (Connection conn = dataSource.getConnection()) {
            boolean oldAutoCommit = conn.getAutoCommit();
            conn.setAutoCommit(false);
            try (PreparedStatement call = conn.prepareStatement("CALL sp_musait_odalari_getir(?, ?, ?, CAST(? AS REFCURSOR))")) {
                call.setDate(1, Date.valueOf(giris));
                call.setDate(2, Date.valueOf(cikis));
                if (odaTipiId == null) {
                    call.setNull(3, Types.INTEGER);
                } else {
                    call.setInt(3, odaTipiId);
                }
                call.setString(4, cursorName);
                call.execute();

                List<Map<String, Object>> rows;
                try (Statement fetch = conn.createStatement();
                     ResultSet rs = fetch.executeQuery("FETCH ALL FROM \"" + cursorName + "\"")) {
                    rows = mapResultSet(rs);
                }
                conn.commit();
                return rows;
            } catch (SQLException ex) {
                conn.rollback();
                throw ex;
            } finally {
                conn.setAutoCommit(oldAutoCommit);
            }
        } catch (SQLException e) {
            throw new RuntimeException("sp_musait_odalari_getir cagrisinda hata: " + e.getMessage(), e);
        }
    }

    /**
     * SP 2: sp_konaklama_toplam_tutar_hesapla
     * Spring transaction baglantisini kullanarak sezon fiyatlari + ek hizmetler toplamini hesaplar ve gunceller.
     */
    public BigDecimal callKonaklamaToplamTutarHesapla(Integer konaklamaId) {
        Connection conn = DataSourceUtils.getConnection(dataSource);
        try (CallableStatement cs = conn.prepareCall("CALL sp_konaklama_toplam_tutar_hesapla(?, ?)")) {
            cs.setInt(1, konaklamaId);
            cs.registerOutParameter(2, Types.NUMERIC);
            cs.setBigDecimal(2, BigDecimal.ZERO);
            cs.execute();
            BigDecimal sonuc = cs.getBigDecimal(2);
            return sonuc != null ? sonuc : BigDecimal.ZERO;
        } catch (SQLException e) {
            throw new RuntimeException("sp_konaklama_toplam_tutar_hesapla cagrisinda hata: " + e.getMessage(), e);
        } finally {
            DataSourceUtils.releaseConnection(conn, dataSource);
        }
    }

    /**
     * SP 3: sp_aylik_doluluk_gelir_raporu
     * Belirtilen yil ve ay icin doluluk orani ve gelir raporunu dondurur.
     */
    public Map<String, Object> callAylikDolulukGelirRaporu(int yil, int ay) {
        String cursorName = "cur_aylik_rapor";
        try (Connection conn = dataSource.getConnection()) {
            boolean oldAutoCommit = conn.getAutoCommit();
            conn.setAutoCommit(false);
            try (PreparedStatement call = conn.prepareStatement("CALL sp_aylik_doluluk_gelir_raporu(?, ?, CAST(? AS REFCURSOR))")) {
                call.setInt(1, yil);
                call.setInt(2, ay);
                call.setString(3, cursorName);
                call.execute();

                List<Map<String, Object>> rows;
                try (Statement fetch = conn.createStatement();
                     ResultSet rs = fetch.executeQuery("FETCH ALL FROM \"" + cursorName + "\"")) {
                    rows = mapResultSet(rs);
                }
                conn.commit();
                return rows.isEmpty() ? Collections.emptyMap() : rows.get(0);
            } catch (SQLException ex) {
                conn.rollback();
                throw ex;
            } finally {
                conn.setAutoCommit(oldAutoCommit);
            }
        } catch (SQLException e) {
            throw new RuntimeException("sp_aylik_doluluk_gelir_raporu cagrisinda hata: " + e.getMessage(), e);
        }
    }

    /**
     * SP 4 (Yardimci): sp_rezervasyon_fiyat_hesapla
     * Rezervasyon oncesi her gecenin sezon fiyatlari toplamini hesaplar.
     */
    public BigDecimal callRezervasyonFiyatHesapla(Integer odaId, LocalDate giris, LocalDate cikis) {
        Connection conn = DataSourceUtils.getConnection(dataSource);
        try (CallableStatement cs = conn.prepareCall("CALL sp_rezervasyon_fiyat_hesapla(?, ?, ?, ?)")) {
            cs.setInt(1, odaId);
            cs.setDate(2, Date.valueOf(giris));
            cs.setDate(3, Date.valueOf(cikis));
            cs.registerOutParameter(4, Types.NUMERIC);
            cs.setBigDecimal(4, BigDecimal.ZERO);
            cs.execute();
            BigDecimal sonuc = cs.getBigDecimal(4);
            return sonuc != null ? sonuc : BigDecimal.ZERO;
        } catch (SQLException e) {
            throw new RuntimeException("sp_rezervasyon_fiyat_hesapla cagrisinda hata: " + e.getMessage(), e);
        } finally {
            DataSourceUtils.releaseConnection(conn, dataSource);
        }
    }

    /**
     * VIEW 1: vw_bugun_giris_cikis_misafirler
     */
    public List<Map<String, Object>> getBugunGirisCikisView() {
        return jdbcTemplate.queryForList("SELECT * FROM vw_bugun_giris_cikis_misafirler");
    }

    /**
     * VIEW 2: vw_oda_durum_son_temizlik
     */
    public List<Map<String, Object>> getOdaDurumSonTemizlikView() {
        return jdbcTemplate.queryForList("SELECT * FROM vw_oda_durum_son_temizlik");
    }

    /**
     * VIEW 3 (EK): vw_oda_tipi_gelir_ozeti
     */
    public List<Map<String, Object>> getOdaTipiGelirOzetiView() {
        return jdbcTemplate.queryForList("SELECT * FROM vw_oda_tipi_gelir_ozeti");
    }

    private List<Map<String, Object>> mapResultSet(ResultSet rs) throws SQLException {
        List<Map<String, Object>> result = new ArrayList<>();
        ResultSetMetaData meta = rs.getMetaData();
        int colCount = meta.getColumnCount();
        while (rs.next()) {
            Map<String, Object> row = new LinkedHashMap<>();
            for (int i = 1; i <= colCount; i++) {
                row.put(meta.getColumnLabel(i), rs.getObject(i));
            }
            result.add(row);
        }
        return result;
    }
}
