package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.Oda;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface OdaRepository extends JpaRepository<Oda, Integer> {
    Optional<Oda> findByOdaNumarasi(String odaNumarasi);
    List<Oda> findByOdaTipiOdaTipiIdOrderByOdaNumarasiAsc(Integer odaTipiId);
    List<Oda> findAllByOrderByOdaNumarasiAsc();
}
